# What the watchman does next with the conversation of a post. Pure.
from dataclasses import dataclass
from enum import Enum

from outils import config
from outils.journal import Mission


class Action(Enum):
    NONE = "none"
    START = "start"  # open a conversation: a mission is running without one
    RELAY = "relay"  # the account is full: go on from the notes, on another account
    REMIND = "remind"  # nothing moves and no calculation runs
    BLOCK = "block"  # give the mission back to the lead as stuck
    CLOSE = "close"  # mission handed in


class CalculationAction(Enum):
    NONE = "none"
    WARN = "warn"
    STOP = "stop"


@dataclass(frozen=True, slots=True)
class PostState:
    has_conversation: bool
    idle_s: float  # since the last line of the conversation
    has_calculation: bool
    is_waiting: bool  # sleeps until a line of the journal concerns it
    is_account_full: bool
    reminded_ago_s: float | None  # None: no reminder for this mission


def is_relay_due(state: PostState) -> bool:
    """A calculation dies with its conversation: let it finish, and let the notes be written."""
    return state.has_conversation and state.is_account_full and not state.has_calculation and state.idle_s >= config.RELAY_IDLE_S


def is_lead_reminder_due(state: PostState) -> bool:
    """The lead has no mission to block: he is reminded again and again. Without it he stayed asleep three hours after his account had room again."""
    is_still = not state.has_calculation and not state.is_waiting and state.idle_s >= config.IDLE_REMINDER_S
    is_time = state.reminded_ago_s is None or state.reminded_ago_s >= config.IDLE_REMINDER_S
    return state.has_conversation and not state.is_account_full and is_still and is_time


def decide_calculation(*, age_s: float, is_warned: bool) -> CalculationAction:
    """A post once waited thirty minutes for a measure nobody had asked for, with six cores. Never stopped without a warning."""
    if not is_warned:
        return CalculationAction.WARN if age_s >= config.CALCULATION_WARN_S else CalculationAction.NONE
    return CalculationAction.STOP if age_s >= config.CALCULATION_STOP_S else CalculationAction.NONE


def decide_action(*, running: Mission | None, last_ended_ago_s: float | None, state: PostState) -> Action:
    if running is None:
        is_over = last_ended_ago_s is None or last_ended_ago_s >= config.CLOSE_GRACE_S
        return Action.CLOSE if state.has_conversation and is_over else Action.NONE
    if not state.has_conversation:
        return Action.BLOCK if running.start_count >= config.MAX_START_COUNT else Action.START
    if state.is_account_full:
        return Action.RELAY if is_relay_due(state) else Action.NONE
    if state.has_calculation or state.is_waiting or state.idle_s < config.IDLE_REMINDER_S:
        return Action.NONE
    if state.reminded_ago_s is None:
        return Action.REMIND
    return Action.BLOCK if state.reminded_ago_s >= config.IDLE_REMINDER_S else Action.NONE
