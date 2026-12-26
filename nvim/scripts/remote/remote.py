
import os
import json
import shlex
import shutil
import argparse
import subprocess
from pathlib import Path

DEFAULT_REMOTE_PATH = "/tmp/mvim"
CONFIG_FILE = Path(__file__).with_name("config.json")

def load_config():
    try:
        with CONFIG_FILE.open(encoding="utf-8") as file:
            config = json.load(file)
    except FileNotFoundError:
        raise SystemExit(f"Configuration not found: {CONFIG_FILE}")
    except json.JSONDecodeError as error:
        raise SystemExit(f"Invalid JSON configuration: {error}")

    if config.get("version") != 1:
        raise SystemExit("Unsupported configuration version")

    connections = config.get("connections")
    if not isinstance(connections, list):
        raise SystemExit("'Connections' must be a list")

    ids = [ item.get("id") for item in connections ]
    if any(not isinstance(item, str) or not item for item in ids):
        raise SystemExit("Every connection needs a valid ID")

    if len(ids) != len(set(ids)):
        raise SystemExit("Connection IDs must be unique")

    return config

def get_connection(config, connection_id):
    for connection in config["connections"]:
        if connection["id"] == connection_id:
            return connection

    raise SystemExit(f"Connection not found: {connection_id}")

def require_program(name):
    if shutil.which(name) is None:
        raise SystemExit(f"Required program not found: {name}")

def ssh_destination(connection):
    host = connection.get("host")
    user = connection.get("user")

    if not isinstance(host, str) or not host.strip():
        raise SystemExit("SSH connection requires a valid host")

    host = host.strip()
    user = user.strip() if isinstance(user, str) else None

    return f"{user}@{host}" if user else host

def ssh_port(connection):
    port = connection.get("port", 22)

    if not isinstance(port, int) or isinstance(port, bool) or not 1 <= port <= 65535:
        raise SystemExit("Invalid SSH port")

    return str(port)

def generate_ssh_key(path=None):
    require_program("ssh-keygen")

    key_path = Path(path or "~/.ssh/id_ed25519").expanduser()
    if key_path.exists() or key_path.with_suffix(
        key_path.suffix + ".pub"
    ).exists():
        raise SystemExit(f"SSH key already exists: {key_path}")

    key_path.parent.mkdir(parents=True, exist_ok=True)
    command = [
        "ssh-keygen",
        "-t", "ed25519",
        "-a", "64",
        "-f", str(key_path),
        "-C", "remote-manager"
    ]

    subprocess.run(command, check=True)
    print(f"SSH key generated: {key_path}")

def setup_ssh_key(connection, key_path=None):
    if connection["type"] != "ssh":
        raise SystemExit("SSH keys require an SSH connection")

    require_program("ssh-copy-id")

    key_path = Path(
        key_path or connection.get("identity_file") or "~/.ssh/id_ed25519").expanduser()
    public_key = Path(f"{key_path}.pub")

    if not public_key.is_file():
        raise SystemExit(f"Public key not found: {public_key}")

    command = [
        "ssh-copy-id",
        "-i", str(public_key),
        "-p", ssh_port(connection),
        ssh_destination(connection)
    ]

    subprocess.run(command, check=True)

def ssh_identity_file(connection):
    identity_file = connection.get("identity_file")
    if identity_file is None:
        return None

    if not isinstance(identity_file, str) or not identity_file.strip():
        raise SystemExit("Invalid SSH identify file")

    key_path = Path(identity_file).expanduser()
    if not key_path.is_file():
        raise SystemExit(f"SSH identify file not found: {key_path}")
    
    return str(key_path)

def remote_path(connection):
    path = connection.get("remote_path")

    if path is None or not isinstance(path, str) or not path.strip():
        return DEFAULT_REMOTE_PATH

    path = path.strip()
    if not path.startswith("/"):
        raise SystemExit("Remote path must be absolute")

    return path.rstrip("/") or "/"

def connect(connection, mode=None):
    connection_type = connection["type"]

    if connection_type == "ssh":
        command = [
            "ssh",
            "-p", ssh_port(connection),
        ]

        identity_file = ssh_identity_file(connection)
        if identity_file:
            command.extend(["-i", identity_file])
        
        command.append(ssh_destination(connection))
    
    elif connection_type == "serie":
        device = connection.get("device")
        baudrate = connection.get("baudrate", 115200)
       
        if not isinstance(device, str) or not device.strip():
            raise SystemExit("Serial connection requires a valid device")

        command = [ 
            "tio", 
            "-b", baudrate, 
            device.strip()
        ]
    else:
        raise SystemExit(f"Unsupported connection type: {connection_type}")

    require_program(command[0])

    if not all(isinstance(arg, str) for arg in command):
        raise SystemExit("Invalid command arguments")

    os.execvp(command[0], command)

def send_file(connection, source):
    if connection["type"] != "ssh":
        raise SystemExit("File transfer requires an SHS connection")
    
    require_program("scp")
    source_path = Path(source).expanduser()
    
    if not source_path.is_file():
        raise SystemExit(f"Source file not found: {source_path}")

    destination = ensure_remote_directory(connection)
    remote = ssh_destination(connection)

    command = [
        "scp",
        "-P", ssh_port(connection),
    ]

    identity_file = ssh_identity_file(connection)
    if identity_file:
        command.extend(["-i", identity_file])
    
    command.extend([
        str(source_path),
        f"{remote}:{destination}/"
    ])

    os.execvp(command[0], command)


def copy(connection, source, destination, download=False, recursive=False):
    if connection["type"] != "ssh":
        raise SystemExit("SCP requires an SSH connection")

    require_program("scp")

    remote = ssh_destination(connection)
    command = [ "scp", "-P", ssh_port(connection) ]

    identity_file = ssh_identity_file(connection)
    if identity_file:
        command.extend(["-i", identity_file])

    if recursive:
        command.append("-r")

    if download:
        command.extend([
            f"{remote}:{source}",
            destination,
        ])
    else:
        command.extend([
            source,
            f"{remote}:{destination}"
        ])

    os.execvp(command[0], command)

def ensure_remote_directory(connection):
    
    path = remote_path(connection)

    command = [ "ssh", "-p", ssh_port(connection) ]
    identity_file = ssh_identity_file(connection)
    if identity_file:
        command.extend(["-i", identity_file])

    command.extend([ssh_destination(connection),
        f"mkdir -p -- {shlex.quote(path)}"
    ])
    
    subprocess.run(command, check=True)
    return path

def list_connections(config, as_json=False):
    connections = config["connections"]

    if as_json:
        print(json.dumps(connections, indent=2))
        return

    for connection in connections:
        print(
            f"{connection['id']:<15}",
            f"{connection['name']:<25}",
            f"{connection['type']}",
        )
      

def main():
    parser = argparse.ArgumentParser(
        description="Neovim Remote Manager"
    )

    subparsers = parser.add_subparsers(
        dest="action",
        required=True
    )

    list_parser = subparsers.add_parser("list")
    list_parser.add_argument("--json", action="store_true")

    connect_parser = subparsers.add_parser("connect")
    connect_parser.add_argument("id")
    connect_parser.add_argument("--mode", choices=["ssh", "serie"])

    keygen_parser = subparsers.add_parser("keygen")
    keygen_parser.add_argument("--path")

    setup_parser = subparsers.add_parser("setup-key")
    setup_parser.add_argument("id")
    setup_parser.add_argument("--key")

    copy_parser = subparsers.add_parser("copy")
    copy_parser.add_argument("id")    
    copy_parser.add_argument("source")
    copy_parser.add_argument("destination")
    copy_parser.add_argument("--download", action="store_true")
    copy_parser.add_argument("-r", "--recursive", action="store_true")

    send_parser = subparsers.add_parser("send")
    send_parser.add_argument("id")
    send_parser.add_argument("source")
    
    args = parser.parse_args()
    config = load_config()

    if args.action == "list":
        list_connections(config, args.json)
    elif args.action == "connect":
        connection = get_connection(config, args.id)
        connect(connection, args.mode)
    elif args.action == "keygen":
        generate_ssh_key(args.path)
    elif args.action == "setup-key":
        connection = get_connection(config, args.id)
        setup_ssh_key(connection, args.key)
    elif args.action == "copy":
        connection = get_connection(config, args.id)

        copy(
            connection, 
            args.source, 
            args.destination, 
            args.download, 
            args.recursive)
    elif args.action == "send":
       connection = get_connection(config, args.id) 
       send_file(connection, args.source)

if __name__ == "__main__":
    main()
