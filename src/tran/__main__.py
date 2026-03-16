import sys
from .app import TranApp


def main():
    app = TranApp(sys.argv)
    sys.exit(app.run())


if __name__ == "__main__":
    main()
