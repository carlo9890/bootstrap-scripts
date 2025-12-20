# Bootstrap Scripts

Scripts for setting up a fresh Linux installation.

---

## Run the init script

Choose the script for your distribution:

```bash
# Debian/Ubuntu
./init-debian.sh

# Arch Linux
./init-arch.sh

# Fedora
./init-fedora.sh
```

These scripts install git, openssh-server, gh (GitHub CLI), and Google Chrome.

---

## Login to GitHub

```bash
gh auth login
```

---

## Run setup

```bash
./setup.sh
```

This clones the setup repository and runs the installation script.
