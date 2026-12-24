import socket
import threading

HOST = "0.0.0.0"
PORT = 5000


def receive_messages(client):
    try:
        while True:
            data = client.recv(1024)

            if not data:
                break

            message = data.decode("utf-8").strip()
            print(f"\nAndroid: {message}")

    except OSError:
        pass

    print("\nAndroid disconnected.")


def main():
    server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)

    server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    server.bind((HOST, PORT))
    server.listen(1)

    print("================================")
    print("     PC Mobile Messenger")
    print("================================")
    print(f"Server listening on port {PORT}")
    print("Waiting for Android connection...")

    client, address = server.accept()

    print(f"\nAndroid connected: {address}")

    client.sendall(b"Hello from PC Server!\n")

    receiver = threading.Thread(
        target=receive_messages,
        args=(client,),
        daemon=True
    )
    receiver.start()

    try:
        while True:
            message = input("PC: ")

            if message.lower() == "exit":
                break

            client.sendall((message + "\n").encode("utf-8"))

    except (ConnectionError, OSError, EOFError):
        print("\nConnection closed.")

    finally:
        client.close()
        server.close()
        print("Server stopped.")


if __name__ == "__main__":
    main()
