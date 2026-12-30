# The look of the feats, in one place: colours, sizes and round corners of the list, the rail, the bubble, the detail and the card at the end. Named by what they are for.
# The values are those of the pictures the user said yes to (docs/artiste/hauts_faits/a_montrer.jpg). Units of the game: 390 wide, a phone of 360 shows them at 0.923.
# What every sheet shares stays in feuille.gd: the side, the title, the button « Retour » and its room.
class_name Style
extends RefCounted

# Colours
const INK := TouchZone.NIGHT
const PAPER := TouchZone.CREAM
const MEDAL := TouchZone.YELLOW  # what is won
const HELD := TouchZone.YELLOW  # what the finger is on; its medal then takes PAPER, and what is behind the medal is HELD
const LINE := Color("e6d8b6")  # the thin lines, and the band behind the name of a level
const RAIL := TouchZone.SAND
const RAIL_DOT := Color("91876d")  # contrast with the paper: 3.06, 3 are needed
const TICK_DISC := Color("1f8a3b")
const TICK := Color.WHITE

# The list
const LIST_TOP := 58.0  # where the rows begin, under the title
const LIST_TITLE_Y := 31.0
const ROW_HEIGHT := 52.0  # 48 pixels of a phone 360 wide
const ROW_HEIGHT_MAX := 64.0  # a short list spreads out on the sheet, up to this
const ROW_HEIGHT_LYING := 48.0  # GameScreen.is_lying()
const ROW_TEXT_SIZE := 17
const ROW_TEXT_X := 55.0
const ROW_ICON_X := 30.0  # its middle
const ROW_ICON_RADIUS := 16.0
const ROW_LINE_WIDTH := 1.0  # between two rows, from ROW_TEXT_X
const LEVEL_HEIGHT := 36.0  # the band with the name of a level, which stays at the top
const LEVEL_HEIGHT_LYING := 34.0
const LEVEL_TEXT_SIZE := 20
const LIST_END_GAP := 8.0  # above the buttons
const LIST_END_LINE_WIDTH := 2.0  # only when the list goes on below

# The rail, on the right of the list
const RAIL_LEVELS_MIN := 5  # none for fewer levels
const RAIL_X := 367.0
const RAIL_TOP := 44.0
const RAIL_BOTTOM := 34.0  # from the bottom of the paper
const RAIL_WIDTH := 3.0
const RAIL_ROOM := 25.0  # the rows stop this far before RAIL_X
const RAIL_TOUCH_WIDTH := 48.0  # from the right edge of the paper: all of it takes the finger
const RAIL_DOT_RADIUS := 4.0
const CURSOR_SIZE := Vector2(22.0, 44.0)  # HELD, with a line of INK
const CURSOR_CORNER := 11.0

# The bubble beside the thumb: the name of the level, between its two neighbours. INK, with a line of PAPER
const BUBBLE_SIZE := Vector2(262.0, 116.0)
const BUBBLE_CORNER := 20.0
const BUBBLE_TO_RAIL := 40.0  # from its right side to RAIL_X
const BUBBLE_UP := 20.0  # its middle, above the dot
const BUBBLE_MARGIN := 8.0  # to the top of the paper and to the end of the list
const BUBBLE_STEP := 36.0  # between two names
const BUBBLE_TEXT := TouchZone.CREAM
const BUBBLE_TEXT_SIZE := 26
const BUBBLE_NEAR_TEXT := TouchZone.SAND
const BUBBLE_NEAR_TEXT_SIZE := 17

# The detail of one feat
const DETAIL_ICON_AT := Vector2(46.0, 46.0)  # its middle
const DETAIL_ICON_RADIUS := 26.0
const DETAIL_TEXT_X := 86.0
const DETAIL_TEXT_SIZE := 24
const DETAIL_TEXT_STEP := 29.0  # from one line to the next
const DETAIL_FACTS_Y := 92.0  # the first thin line, under a sentence of one line
const DETAIL_FACTS_Y_LONG := 104.0  # under a sentence of two lines
const DETAIL_LINE_WIDTH := 2.0
const DETAIL_FACT_SIZE := 19
const DETAIL_BEST_SIZE := 32
const DETAIL_PLACE_HEIGHT := 44.0  # the level and the day
const DETAIL_BEST_HEIGHT := 58.0
const DETAIL_BALL_HEIGHT := 44.0  # its words; the Uravi is under them, in the middle of what is left
const DETAIL_BALL_WIDTH := 230.0  # at most: a screen that lies leaves less
const DETAIL_END_GAP := 14.0  # above and under the Uravi

# The arrow of its « Retour », back to the list: from the middle of the round plate
const ARROW_WIDTH := 4.0
const ARROW_SHAFT: Array[Vector2] = [Vector2(-11.0, 0.0), Vector2(13.0, 0.0)]
const ARROW_HEAD: Array[Vector2] = [Vector2(-2.0, -10.0), Vector2(-12.0, 0.0), Vector2(-2.0, 10.0)]

# The cards at the end of a game, one for each feat (docs/ux/cartes_fin.md). PAPER, with a line of INK
const CARD_MARGIN := 18.0  # to the right side of the screen; its width is GameScreen.WIDTH - 2 * CARD_MARGIN
const CARD_TOP := 26.0  # of the first one
const CARD_COLUMN_GAP := 12.0
const CARD_ROWS_LYING := 3  # GameScreen.is_lying(): the next ones are in a second column, on the left
const CARD_NORMAL_MOST := 4  # on an upright screen: with more, all are small
const CARD_CORNER := 20.0
const CARD_LINE_WIDTH := 2.0
const CARD_WORD_SIZE := 17
const CARD_WORD_HEIGHT := 11.2  # of its capitals: the word and the title are one block, in the middle of the card
const CARD_BALL_SIDE := 14.0  # from the Uravi, or the title without one, to the right side of the card
const CARD_BALL_GAP := 8.0  # from the title to the Uravi
# height, gap: of a card, and to the next. icon_x: its middle. title_step: from one line to the next. ball: the side of its picture
const CARD_NORMAL := {"height": 72.0, "gap": 8.0, "icon_x": 36.0, "icon_radius": 22.0, "text_x": 70.0, "title_size": 20, "title_step": 21.0, "ball": 46.0}
const CARD_SMALL := {"height": 64.0, "gap": 6.0, "icon_x": 34.0, "icon_radius": 20.0, "text_x": 65.0, "title_size": 17, "title_step": 18.0, "ball": 44.0}
