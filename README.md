# User-Group-Configuration-in-Linux
Final task of the [Privileges and Users in Linux](https://stepik.org/course/229493/syllabus) course  
## 1. Environment Preparation

Ubuntu 24.04 LTS
`multipass start vm1`
`multipass shell vm1`

## 2. Creating Users and Groups

### 2.1 Create groups: devteam, qateam, ops.

```bash
sudo groupadd devteam
sudo groupadd qateam
sudo groupadd ops
```

### 2.2 Create several users:

```bash
sudo useradd -m -s /bin/bash alice
sudo useradd -m -s /bin/bash alex
sudo usermod -aG devteam alice
sudo usermod -aG devteam alex

sudo useradd -m -s /bin/bash bob
sudo usermod -aG qateam bob

sudo useradd -m -s /bin/bash charlie
sudo usermod -aG ops charlie

sudo chpasswd
alice:12345  
alex:23456  
bob:34567  
charlie:45678
```

### 2.3 Ensure that when creating accounts, files from `/etc/skel` are copied into the home directory.

### 2.4 Configure password policies (via `chage` or similar tools) so users must change their password after a certain time.

```bash
chage -M 90 -W 7 alice
chage -M 90 -W 7 alex
chage -M 90 -W 7 bob
chage -M 90 -W 7 charlie
```

## 3. Group and Individual Permissions

### 3.1 Create directory `/srv/projects/` for code (for devteam developers).

```bash
sudo mkdir -p /srv/projects/
sudo chown :devteam /srv/projects/
sudo chmod 775 /srv/projects/
```

### 3.2 Create directory `/srv/logs/` for logs.

```bash
sudo mkdir -p /srv/logs/
sudo chown :ops /srv/logs/
sudo chmod 770 /srv/logs/
sudo setfacl -m g:qateam:r /srv/logs/
sudo setfacl -m g:devteam:r /srv/logs/
```

### 3.3 Check if the SGID bit should be used on `/srv/projects/` so that new files inherit the group.

```bash
sudo chmod g+s /srv/projects/
```

### 3.4 Set a Sticky bit on a shared directory (e.g. `/tmp/sharedtest/`) so everyone can write files, but only the owner or root can delete them.

```bash
sudo mkdir /tmp/sharedtest/
sudo chmod 1757 /tmp/sharedtest/
```

## 4. Advanced ACLs (if needed)

### 4.1 Suppose one developer (alex) should have extended `rw` rights on `/srv/logs/app1/`, while others only have read.

```bash
sudo mkdir /srv/logs/app1/
sudo chown :ops /srv/logs/app1/
sudo chmod 775 /srv/logs/app1/
```

### 4.2 Use `setfacl` and `getfacl` to give alex additional rights.

```bash
sudo setfacl -m u:alex:rw /srv/logs/app1/
```

### 4.3 Verify that the mask does not cut required bits.

```bash
sudo getfacl /srv/logs/app1/
```

## 5. Service Accounts and Security

### 5.1 Create a system user nginx with UID < 1000, without a login shell.

```bash
sudo useradd -u 980 -M -r -s /usr/sbin/nologin nginx
```

### 5.2 Set permissions on `/srv/www/` so that nginx can read website files but not give full access to others.

```bash
sudo mkdir /srv/www/
```

### 5.3 (Optional) Create another service account, e.g. for Jenkins.

```bash
sudo useradd -u 981 -M -r -s /usr/sbin/nologin jenkins
```

## 6. root and sudo

### 6.1 Disable direct SSH login for root.

### 6.2 Configure sudoers so that:

* charlie (from ops) can restart services (e.g. `systemctl restart nginx`).
* bob (from qateam) can only use sudo to read `/var/log/secure` or `auth.log`.
* alice (from devteam) can run all commands as root, but must enter a password.
* (Optional) alex can edit only one configuration file but not access others.

```bash
charlie ALL=(ALL) NOPASSWD: /bin/systemctl restart nginx
bob     ALL=(ALL) NOPASSWD: /bin/cat /var/log/secure, /bin/cat /var/log/auth.log
alice   ALL=(ALL) ALL
alex    ALL=(ALL) sudoedit /etc/nginx/nginx.conf
```

## 7. umask and File Creation

### 7.1 Set `umask` 027 or 002 (depending on policy).

```bash
umask 027
```

### 7.2 Check the permissions of created files.

```bash
umask 027
touch file
ls -l | grep file
```

### 7.3 (Optional) Configure permanent umask in `/etc/profile` or `~/.bashrc`.

```bash
umask 002
umask
source ~/.bashrc
umask
```

## 8. Automated Onboarding (bonus)

### 8.1 Write a small script (Bash, Python, or Ansible) to create multiple new users (e.g. devuser1, devuser2) and add them to devteam.

### 8.2 Generate temporary passwords or SSH keys, display or save them to a file.

### 8.3 Ensure that users are required to change their password at first login.

```bash
sudo ./onboarding.sh
User devuser1 with group devteam has been created
User devuser2 with group devteam has been created
Passwords were saved at ./user_passwords.txt
cat ./user_passwords.txt
devuser1 : fOU3oQbobaq1Uvx4
devuser2 : cZ3Ep2kdUVmdwx38
su devuser1
Password:
You are required to change your password immediately (administrator enforced).
Changing password for devuser1.
```

**Script:**

```bash
#!/bin/bash

set -euo pipefail

USERS=("devuser1" "devuser2")
GROUP="devteam"
PASSFILE="./user_passwords.txt"

if ! getent group "$GROUP" > /dev/null; then
    sudo groupadd "$GROUP"
    echo "Group $GROUP has been created"
fi

> "$PASSFILE"

for USER in "${USERS[@]}"; do
    if id "$USER" &>/dev/null; then
        echo "User $USER already exists, skip"
        continue
    fi

    sudo useradd -m -s /bin/bash -G "$GROUP" "$USER"

    PASSWORD=$(openssl rand -base64 12)

    echo "$USER:$PASSWORD" | sudo chpasswd

    sudo chage -d 0 "$USER"

    echo "$USER : $PASSWORD" >> "$PASSFILE"

    echo "User $USER with group $GROUP has been created"
done

echo "Passwords were saved at $PASSFILE"
```

## 9. Logs and Audit

### 9.1 Check `/var/log/auth.log` (Debian/Ubuntu) or `/var/log/secure` (RHEL/CentOS) for login and sudo records.

```bash
tail /var/log/auth.log
```

### 9.2 Use `last` to see recent sessions.

```bash
last
```

### 9.3 (Optional) Enable and configure auditd to log read/write operations in `/srv/logs/` or `/etc/passwd`.

```bash
sudo apt install auditd -y
sudo auditctl -w /srv/logs -p rwxa -k logs_monitor
sudo ausearch -f /srv/logs
```

## 10. Verification

### 10.1 Ensure all users can log in and access the required directories.
```bash
ubuntu@vm1:~$ su alice
Password: 
alice@vm1:/home/ubuntu$ cd /srv/projects/
alice@vm1:/srv/projects$ exit
exit
ubuntu@vm1:~$ su alex
Password: 
alex@vm1:/home/ubuntu$ cd /srv/projects/
alex@vm1:/srv/projects$ exit
exit
ubuntu@vm1:~$ su bob
Password: 
bob@vm1:/home/ubuntu$ cd /srv/logs/
bob@vm1:/srv/logs$ exit
exit
ubuntu@vm1:~$ su charlie
Password: 
charlie@vm1:/home/ubuntu$ cd /srv/logs/
charlie@vm1:/srv/logs$ exit
```
### 10.2 Verify that bob (QA) cannot delete devteam files, and that sticky bit works as intended.
```bash
bob@vm1:/srv$ rm ./projects/file 
rm: remove write-protected regular empty file './projects/file'? yes
rm: cannot remove './projects/file': Permission denied
bob@vm1:/srv$ ls -l ./projects/
total 0
-rw-rw-r-- 1 alice devteam 0 Sep 28 23:34 file
```  

```bash
ubuntu@vm1:/srv$ ls -l /tmp
total 32
drwxr-xrwt 2 root root 4096 Sep 28 23:39 sharedtest
```  
### 10.3 Test sudoers: charlie should be able to `sudo systemctl restart nginx`.
```bash
charlie@vm1:/srv$ sudo systemctl restart nginx
Failed to restart nginx.service: Unit nginx.service not found.
```
### 10.4 For ACLs: check `getfacl /srv/logs/app1/` to ensure alex has `rw` rights.
```bash
ubuntu@vm1:/srv$ getfacl /srv/logs/app1/
getfacl: Removing leading '/' from absolute path names
# file: srv/logs/app1/
# owner: root
# group: ops
user::rwx
user:alex:rw-
group::rwx
mask::rwx
other::r-x
```
