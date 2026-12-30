# Runs a command on the PC of the user when it is on, here when it is off. One file, three ends, standard library only.
#   python -m outils.pc COMMAND...   in a post: same command, same paths, same files; the changed files come back
#   python -m outils.pc --etat       says whether the PC is there
#   python -m outils.pc --relais     server end of the link, started by the PC through ssh
#   python3 pc.py --boite            PC end, as root in a closed Linux box: no network, no file of the user
# Any trouble with the link and the command is run here instead. Side effects: processes, disk, one local socket.
import asyncio
import contextlib
import fcntl
import hashlib
import json
import os
import queue
import re
import shutil
import signal
import socket
import struct
import subprocess
import sys
import threading
import time
from pathlib import Path

SOCKET_PATH = "/tmp/uraviton_pc.sock"
PLACE_COUNT = 3  # commands at once on the PC; the next one runs on the server
THREAD_COUNT = 12  # of the 16 of the PC: the user keeps the others
SILENCE_S = 20  # without a word from the PC, it is off
HEARTBEAT_S = 4
CHUNK_BYTES = 512 * 1024
MAX_SENT_BYTES = 1_500_000_000
MAX_STORE_BYTES = 6_000_000_000
STORE_DIR = Path("/var/uraviton/blocs")
JOBS_DIR = Path("/var/uraviton/travaux")
USER_ID = 1001
IN_BOX = "URAVITON_PC"
JOURNAL = "/partage/journal.jsonl"  # which commit is which version
MARKS = "/partage/etat/verifies"  # games which passed all their tests, there or here
READ_ONLY_ROOTS = ("/avis", "/original", JOURNAL)
ROOTS = ("/base/", "/tmp/")
BOX_FOLDERS = ("base", "tmp", "avis", "original", "partage")
PATH_PATTERN = re.compile(r"(?<![\w.])/(?:base|tmp)/[\w./+@-]+")
PRIVATE_NAME = re.compile(r"CLAUDE|ANTHROPIC|TOKEN|SECRET|KEY|PASS|COMPTE|CREDENTIAL|SSH", re.I)
MACHINE_NAMES = frozenset({"PATH", "HOME", "PWD", "OLDPWD", "SHLVL", "_", "HOSTNAME", "USER", "LOGNAME", "SHELL", "TERM", "TMUX", "TMUX_PANE", "TMPDIR", "DISPLAY"})
LEFT_BEHIND = re.compile(r"/(?:\.git|__pycache__)(?:/|$)|^/tmp/(?:\.X|\.org\.chromium|xvfb-run|tmp|org\.chromium|playwright|\.com\.google|mesa|runtime)")


# ---- What travels: a small JSON header and bytes

def pack(header: dict, body: bytes = b"") -> bytes:
    text = json.dumps(header).encode()
    return struct.pack(">II", len(text), len(body)) + text + body


def read_exactly(stream, size: int) -> bytes:
    parts = []
    while size:
        part = stream.read(min(size, 1 << 20))
        if not part:
            raise EOFError
        parts.append(part)
        size -= len(part)
    return b"".join(parts)


def read_frame(stream) -> tuple[dict, bytes]:
    head, body = struct.unpack(">II", read_exactly(stream, 8))
    return json.loads(read_exactly(stream, head)), read_exactly(stream, body)


def compute_hash(path: str) -> str:
    with open(path, "rb") as file:
        return hashlib.file_digest(file, lambda: hashlib.blake2b(digest_size=20)).hexdigest()


def list_files(root: str) -> dict[str, list]:
    """path -> [mode, time, size, link target or None]. Empty folders too: size -1."""
    found: dict[str, list] = {}

    def add(path: str) -> None:
        with contextlib.suppress(FileNotFoundError):
            state = os.lstat(path)
            if os.path.islink(path):
                found[path] = [0o777, state.st_mtime_ns, 0, os.readlink(path)]
            elif os.path.isdir(path):
                found[path] = [state.st_mode & 0o777, 0, -1, None]
            elif os.path.isfile(path):
                found[path] = [state.st_mode & 0o777, state.st_mtime_ns, state.st_size, None]

    add(root)
    for folder, folders, files in os.walk(root):
        folders[:] = [name for name in folders if name != "__pycache__"]
        for name in [*folders, *files]:
            add(os.path.join(folder, name))
    return found


def iterate_chunks(path: str):
    with open(path, "rb") as file:
        chunk = file.read(CHUNK_BYTES)
        while True:
            following = file.read(CHUNK_BYTES)
            yield chunk, not following
            if not following:
                return
            chunk = following


# ---- The post

class LinkLost(Exception):
    pass


def find_workspace(folder: str) -> str:
    for parent in [Path(folder), *Path(folder).parents]:
        if (parent / ".git").exists():
            return str(parent)
    return folder


def find_named_paths(words: list[str]) -> set[str]:
    return {os.path.normpath(path) for word in words for path in PATH_PATTERN.findall(word)} - {"/tmp", "/base"}


def is_allowed(path: str) -> bool:
    return path == os.path.normpath(path) and path.startswith((*ROOTS, MARKS + "/"))


def try_on_pc(command: list[str]) -> int:
    folder = os.getcwd()
    if any("/ressources" in word for word in command):
        raise LinkLost("/ressources reste sur le serveur")
    if not folder.startswith(ROOTS):
        raise LinkLost("dossier hors de /base et /tmp")
    environment = {name: value for name, value in os.environ.items() if name not in MACHINE_NAMES and not PRIVATE_NAME.search(name) and "/comptes" not in value}
    link = socket.socket(socket.AF_UNIX)
    try:
        link.connect(SOCKET_PATH)
    except OSError as error:
        raise LinkLost("PC éteint ou en pause") from error
    link.settimeout(SILENCE_S * 2)
    stream = link.makefile("rb")
    try:
        named = find_named_paths([*command, *environment.values()])
        roots = {find_workspace(folder), *(path for path in named if os.path.exists(path)), *READ_ONLY_ROOTS, MARKS}
        files: dict[str, list] = {}
        for root in roots:
            if not any(root != other and root.startswith(other + "/") for other in roots):
                files |= list_files(root)
        if sum(max(0, state[2]) for state in files.values()) > MAX_SENT_BYTES:
            raise LinkLost("trop de fichiers à envoyer")
        hashes = {path: compute_hash(path) for path, state in files.items() if state[2] >= 0 and state[3] is None}
        order = {"commande": command, "dossier": folder, "environnement": environment, "fichiers": files, "empreintes": hashes,
                 "parents": sorted({os.path.dirname(path) for path in named if not os.path.exists(path)} | {folder})}
        body = json.dumps(order).encode()
        for start in range(0, len(body), CHUNK_BYTES):
            link.sendall(pack({"t": "travail", "fin": start + CHUNK_BYTES >= len(body)}, body[start:start + CHUNK_BYTES]))
        return follow(link, stream, {value: path for path, value in hashes.items()})
    except (OSError, EOFError) as error:
        raise LinkLost("PC perdu en route") from error
    finally:
        link.close()


def follow(link: socket.socket, stream, sources: dict[str, str]) -> int:
    received: dict[str, object] = {}
    missing = bytearray()
    while True:
        header, body = read_frame(stream)
        match header["t"]:
            case "plein":
                raise LinkLost("PC déjà occupé")
            case "manque":
                missing += body
                if header["fin"]:
                    for value in json.loads(missing):
                        for chunk, is_last in iterate_chunks(sources[value]):
                            link.sendall(pack({"t": "bloc", "h": value, "fin": is_last}, chunk))
                    link.sendall(pack({"t": "pret"}))
            case "vivant":
                pass  # a long command may say nothing: this says that the PC is still there
            case "sortie":
                target = sys.stdout if header["n"] == 1 else sys.stderr
                target.buffer.write(body)
                target.buffer.flush()
            case "fichier" if is_allowed(header["p"]):
                write_received(header, body, received)
            case "lien" if is_allowed(header["p"]):
                Path(header["p"]).unlink(missing_ok=True)
                os.symlink(header["vers"], header["p"])
            case "dossier" if is_allowed(header["p"]):
                os.makedirs(header["p"], exist_ok=True)
            case "retire" if is_allowed(header["p"]):
                with contextlib.suppress(OSError):
                    os.rmdir(header["p"]) if os.path.isdir(header["p"]) and not os.path.islink(header["p"]) else os.unlink(header["p"])
            case "fini":
                return header["code"]
            case "panne":
                raise LinkLost("la boîte du PC a échoué : " + body.decode(errors="replace")[-300:])


def write_received(header: dict, body: bytes, received: dict) -> None:
    path = header["p"]
    if path not in received:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        received[path] = open(path + ".recu", "wb")
    received[path].write(body)
    if header["fin"]:
        received.pop(path).close()
        os.chmod(path + ".recu", header["mode"])
        os.utime(path + ".recu", ns=(header["temps"], header["temps"]))
        os.replace(path + ".recu", path)


def run_here(command: list[str]) -> None:
    sys.stdout.flush()
    sys.stderr.flush()
    os.environ[IN_BOX] = os.environ.get(IN_BOX) or "0"  # chosen once: a tool started by this command does not ask again
    os.execvp(command[0], command)


def run_command(command: list[str]) -> None:
    """On the PC if possible, here otherwise. Never comes back."""
    if os.environ.get(IN_BOX):
        run_here(command)
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))  # closes the link: the PC stops the command
    start_s = time.monotonic()
    try:
        code = try_on_pc(command)
    except LinkLost as reason:
        print(f"[pc] {reason} : je le fais sur le serveur", file=sys.stderr, flush=True)
        signal.signal(signal.SIGTERM, signal.SIG_DFL)
        run_here(command)
    print(f"[pc] fait sur le PC en {time.monotonic() - start_s:.0f} s", file=sys.stderr, flush=True)
    sys.exit(code)


# ---- The relay, in the container of the team

async def relay() -> None:
    loop = asyncio.get_running_loop()
    from_pc = asyncio.StreamReader(limit=1 << 22)
    await loop.connect_read_pipe(lambda: asyncio.StreamReaderProtocol(from_pc), sys.stdin.buffer)
    transport, protocol = await loop.connect_write_pipe(asyncio.streams.FlowControlMixin, sys.stdout.buffer)
    to_pc = asyncio.StreamWriter(transport, protocol, None, loop)
    clients: dict[int, asyncio.StreamWriter] = {}
    count = 0
    sending = asyncio.Lock()

    async def read(stream: asyncio.StreamReader) -> tuple[dict, bytes]:
        head, body = struct.unpack(">II", await stream.readexactly(8))
        return json.loads(await stream.readexactly(head)), await stream.readexactly(body)

    async def send(header: dict, body: bytes = b"") -> None:
        async with sending:
            to_pc.write(pack(header, body))
            await to_pc.drain()

    async def serve(reader: asyncio.StreamReader, writer: asyncio.StreamWriter) -> None:
        nonlocal count
        count += 1
        number = count
        clients[number] = writer
        try:
            while True:
                header, body = await read(reader)
                await send(header | {"id": number}, body)
        except (asyncio.IncompleteReadError, ConnectionError):
            pass
        finally:
            clients.pop(number, None)
            await send({"t": "arrete", "id": number})
            writer.close()

    def drop() -> None:
        with contextlib.suppress(OSError):
            if os.stat(SOCKET_PATH).st_ino == inode:
                os.unlink(SOCKET_PATH)
        os._exit(0)  # every post sees its link closed, and works here again

    await read(from_pc)  # the box is awake before any post may ask
    with contextlib.suppress(FileNotFoundError):
        os.unlink(SOCKET_PATH)
    await asyncio.start_unix_server(serve, SOCKET_PATH, limit=1 << 22)
    inode = os.stat(SOCKET_PATH).st_ino
    while True:
        try:
            header, body = await asyncio.wait_for(read(from_pc), SILENCE_S)
        except (TimeoutError, asyncio.IncompleteReadError, ConnectionError):
            drop()
        number = header.pop("id", None)
        for writer in list(clients.values()) if number is None else filter(None, [clients.get(number)]):
            with contextlib.suppress(ConnectionError):
                writer.write(pack(header, body))
                await writer.drain()


# ---- The box, on the PC

class Box:
    def __init__(self) -> None:
        self.output = os.fdopen(os.dup(1), "wb", buffering=0)
        os.dup2(2, 1)
        self.writing = threading.Lock()
        self.inboxes: dict[int, queue.Queue] = {}
        self.programs: dict[int, subprocess.Popen] = {}
        self.places = threading.Semaphore(PLACE_COUNT)

    def send(self, header: dict, body: bytes = b"") -> None:
        data = memoryview(pack(header, body))
        with self.writing:
            while data:
                data = data[self.output.write(data):]

    def beat(self) -> None:
        while True:
            self.send({"t": "vivant"})
            time.sleep(HEARTBEAT_S)

    def listen(self) -> None:
        threading.Thread(target=self.beat, daemon=True).start()
        while True:
            header, body = read_frame(sys.stdin.buffer)
            number = header["id"]
            if header["t"] == "arrete":
                if inbox := self.inboxes.pop(number, None):
                    inbox.put((header, b""))
                self.stop(number)
                continue
            if number not in self.inboxes:
                if header["t"] != "travail":
                    continue  # the end of a command already refused or stopped
                self.inboxes[number] = queue.Queue()
                threading.Thread(target=self.work, args=(number, self.inboxes[number]), daemon=True).start()
            self.inboxes[number].put((header, body))

    def stop(self, number: int) -> None:
        if program := self.programs.get(number):
            with contextlib.suppress(ProcessLookupError):
                os.killpg(program.pid, signal.SIGKILL)

    def work(self, number: int, inbox: queue.Queue) -> None:
        if not self.places.acquire(blocking=False):
            self.send({"t": "plein", "id": number})
            return
        folder = JOBS_DIR / f"{os.getpid()}_{number}"
        try:
            order = json.loads(self.collect(inbox))
            self.prepare(number, inbox, order, folder)
            code = self.play(number, order, folder)
            if number in self.inboxes:
                self.give_back(number, order, folder)
                self.send({"t": "fini", "id": number, "code": code})
        except InterruptedError:
            pass
        except Exception as error:
            self.send({"t": "panne", "id": number}, f"{type(error).__name__}: {error}".encode())
        finally:
            self.inboxes.pop(number, None)
            self.programs.pop(number, None)
            shutil.rmtree(folder, ignore_errors=True)
            self.places.release()

    @staticmethod
    def take(inbox: queue.Queue) -> tuple[dict, bytes]:
        header, body = inbox.get()
        if header["t"] == "arrete":
            raise InterruptedError
        return header, body

    def collect(self, inbox: queue.Queue) -> bytes:
        parts = bytearray()
        while True:
            header, body = self.take(inbox)
            parts += body
            if header["fin"]:
                return bytes(parts)

    def prepare(self, number: int, inbox: queue.Queue, order: dict, folder: Path) -> None:
        wanted = sorted(set(order["empreintes"].values()))
        missing = json.dumps([value for value in wanted if not (STORE_DIR / value).exists()]).encode()
        for start in range(0, len(missing), CHUNK_BYTES):
            self.send({"t": "manque", "id": number, "fin": start + CHUNK_BYTES >= len(missing)}, missing[start:start + CHUNK_BYTES])
        opened: dict[str, object] = {}
        changed: dict[str, str] = {}  # a file written while it travelled, such as the journal: its newer content serves
        while True:
            header, body = self.take(inbox)
            if header["t"] == "pret":
                break
            value = header["h"]
            if not re.fullmatch(r"[0-9a-f]{40}", value):
                raise ValueError("empreinte refusée")
            partial = STORE_DIR / f"{value}.{number}"
            if value not in opened:
                opened[value] = open(partial, "wb")
            opened[value].write(body)
            if header["fin"]:
                opened.pop(value).close()
                changed[value] = compute_hash(str(partial))
                partial.replace(STORE_DIR / changed[value])
        for name in (*BOX_FOLDERS, MARKS.lstrip("/")):
            (folder / name).mkdir(parents=True, exist_ok=True)
        for parent in order["parents"]:
            self.locate(folder, parent).mkdir(parents=True, exist_ok=True)
        for path, (mode, time_ns, size, link) in sorted(order["fichiers"].items()):
            target = self.locate(folder, path)
            if size < 0:
                target.mkdir(parents=True, exist_ok=True)
                continue
            target.parent.mkdir(parents=True, exist_ok=True)
            if link is not None:
                target.symlink_to(link)
                continue
            value = order["empreintes"][path]
            source = STORE_DIR / changed.get(value, value)
            shutil.copyfile(source, target)
            os.utime(source)  # the oldest used leave first
            target.chmod(mode)
            os.utime(target, ns=(time_ns, time_ns))
        subprocess.run(["chown", "-Rh", f"{USER_ID}:{USER_ID}", str(folder / "base"), str(folder / "tmp"), str(folder / "partage")], check=True)
        (folder / "tmp").chmod(0o1777)

    @staticmethod
    def locate(folder: Path, path: str) -> Path:
        if path != os.path.normpath(path) or not path.startswith((*ROOTS, *READ_ONLY_ROOTS, MARKS)) and path != "/tmp":
            raise ValueError(f"chemin refusé : {path}")
        return folder / path.lstrip("/")

    def play(self, number: int, order: dict, folder: Path) -> int:
        given = json.dumps({"dossier": order["dossier"], "commande": order["commande"], "racine": str(folder)})
        environment = {"PATH": "/usr/local/bin:/usr/local/sbin:/usr/sbin:/usr/bin:/sbin:/bin", "HOME": "/home/ia", "USER": "ia", IN_BOX: "1"}
        program = subprocess.Popen(
            ["unshare", "--mount", "--net", "--pid", "--ipc", "--fork", "--kill-child", "--mount-proc", sys.executable, "-I", __file__, "--dedans", given],
            stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=order["environnement"] | environment, start_new_session=True)
        self.programs[number] = program
        if number not in self.inboxes:
            self.stop(number)

        def forward(stream, channel: int) -> None:
            while part := os.read(stream.fileno(), 65536):
                self.send({"t": "sortie", "id": number, "n": channel}, part)

        readers = [threading.Thread(target=forward, args=pair) for pair in ((program.stdout, 1), (program.stderr, 2))]
        for reader in readers:
            reader.start()
        for reader in readers:
            reader.join()
        code = program.wait()
        return code if code >= 0 else 128 - code

    def give_back(self, number: int, order: dict, folder: Path) -> None:
        before, after = order["fichiers"], {}
        for name in ("base", "tmp", MARKS.lstrip("/")):
            after |= {path[len(str(folder)):]: state for path, state in list_files(str(folder / name)).items()}
        for path, state in sorted(after.items()):
            if path in ("/base", "/tmp", MARKS) or LEFT_BEHIND.search(path) or before.get(path) == state:
                continue
            inside = str(folder) + path
            if state[2] < 0:
                if path not in before:
                    self.send({"t": "dossier", "id": number, "p": path})
            elif state[3] is not None:
                self.send({"t": "lien", "id": number, "p": path, "vers": state[3]})
            else:
                for chunk, is_last in iterate_chunks(inside):
                    self.send({"t": "fichier", "id": number, "p": path, "fin": is_last, "mode": state[0], "temps": state[1]}, chunk)
        for path in sorted(before, reverse=True):
            if path not in after and path.startswith(ROOTS) and not LEFT_BEHIND.search(path):
                self.send({"t": "retire", "id": number, "p": path})


def enter_command(given: dict) -> None:
    """Inside the new namespaces, still root: shows only the files of this command, then gives every right up."""
    def mount(*arguments: str) -> None:
        subprocess.run(["mount", *arguments], check=True)

    root = given["racine"]
    mount("--make-rprivate", "/")
    for name in sorted(BOX_FOLDERS, key="tmp".__eq__):  # /tmp last
        os.makedirs(f"/{name}", exist_ok=True)
        mount("--bind", f"{root}/{name}", f"/{name}")
    for name in ("mnt", "run", "var/uraviton"):
        mount("-t", "tmpfs", "-o", "mode=755", "tmpfs", f"/{name}")
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as link:  # this machine only: no other network exists here
        request = struct.pack("16sH14x", b"lo", 0x1 | 0x40)
        fcntl.ioctl(link.fileno(), 0x8914, request)
    os.chdir(given["dossier"])
    os.execvp("setpriv", ["setpriv", f"--reuid={USER_ID}", f"--regid={USER_ID}", "--clear-groups", "--no-new-privs", "--inh-caps=-all", "--bounding-set=-all", "--", *given["commande"]])


def open_box() -> None:
    os.sched_setaffinity(0, range(min(THREAD_COUNT, os.cpu_count() or 1)))
    os.nice(10)
    shutil.rmtree(JOBS_DIR, ignore_errors=True)
    for folder in (STORE_DIR, JOBS_DIR):
        folder.mkdir(parents=True, exist_ok=True)
    STORE_DIR.parent.chmod(0o700)
    kept = sorted(STORE_DIR.iterdir(), key=lambda path: path.stat().st_mtime, reverse=True)
    total = 0
    for path in kept:
        total += path.stat().st_size
        if total > MAX_STORE_BYTES or "." in path.name:
            path.unlink()
    box = Box()
    try:
        box.listen()
    except EOFError:
        for number in list(box.programs):
            box.stop(number)
        os._exit(0)


def main() -> None:
    match sys.argv[1:]:
        case ["--relais"]:
            asyncio.run(relay())
        case ["--boite"]:
            open_box()
        case ["--dedans", given]:
            enter_command(json.loads(given))
        case ["--etat"]:
            with socket.socket(socket.AF_UNIX) as link:
                print("PC là" if link.connect_ex(SOCKET_PATH) == 0 else "PC éteint ou en pause")
        case [name, *_] if not name.startswith("-"):
            run_command(sys.argv[1:])
        case _:
            raise SystemExit("usage : python -m outils.pc COMMANDE... | --etat")


if __name__ == "__main__":
    main()
