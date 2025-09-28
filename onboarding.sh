#!/bin/bash

set -euo pipefail

USERS=("devuser1" "devuser2")
GROUP="devteam"
PASSFILE="./user_passwords.txt"

if ! getent group "$GROUP" > /dev/null; then
	sudo groupadd "$GROUP:"
	echo "Group $GROUP has been created"
fi

> "$PASSFILE"

for USER in "${USERS[@]}"; do
	if id "$USER" &>/dev/null; then
		echo "User $USER already exist, skip"
		continue
	fi
	
	sudo useradd -m -s /bin/bash -G "$GROUP" "$USER"

	PASSWORD=$(openssl rand -base64 12)

	echo "$USER:$PASSWORD" | sudo chpasswd

	sudo chage -d 0 "$USER"

	echo "$USER : $PASSWORD" >> "$PASSFILE"

	echo "User $USER with group $GROUP has been created"
done

echo "Passwords were save at $PASSFILE"
