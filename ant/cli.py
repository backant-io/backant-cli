import click
import sys
import os
from ant.commands.generate import generate


@click.group(context_settings={"help_option_names": ["-h", "--help"]})
def main():
    """Main CLI entry point."""
    pass


main.add_command(generate)

if __name__ == "__main__":
    main()
