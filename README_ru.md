# User-Group-Configuration-in-Linux
Финальное задание курса [Права и пользователи в Linux](https://stepik.org/course/229493/syllabus)  
## 1. Подготовка окружения
Ubuntu 24.04 LTS  
`multipass start vm1`  
`multipass shell vm1`  

## 2. Создание пользователей и групп
### 2.1 Создайте группы: devteam, qateam, ops.
`sudo groupadd devteam`  
`sudo groupadd qateam`  
`sudo groupadd ops`  

### 2.2 Создайте несколько пользователей:
`sudo useradd -m -s /bin/bash alice`  
`sudo useradd -m -s /bin/bash alex`  
`sudo usermod -aG devteam alice`  
`sudo usermod -aG devteam alex`  
`sudo useradd -m -s /bin/bash bob`  
`sudo usermod -aG qateam bob`  
`sudo useradd -m -s /bin/bash charlie`  
`sudo usermod -aG ops charlie`  

`sudo chpasswd`    
`alice:12345`   
`alex:23456`  
`bob:34567`  
`charlie:45678`  

### 2.3 Убедитесь, что при создании учётных записей в домашний каталог копируются файлы из /etc/skel.
-
### 2.4 Настройте политику паролей (через chage или аналогичные настройки), чтобы пользователи через определённое время должны были сменить пароль.
`chage -M 90 -W 7 alice`   
`chage -M 90 -W 7 alex`  
`chage -M 90 -W 7 bob`  
`chage -M 90 -W 7 charlie`  

## 3. Групповые и индивидуальные права
### 3.1 Создайте директорию /srv/project/ для кода (чтобы работали разработчики — devteam).
`sudo mkdir -p /srv/projects/`  
`sudo chown :devteam /srv/projects/`  
`sudo chmod 775 /srv/projects/`  

### 3.2 Создайте директорию /srv/logs/ для логов.
`sudo mkdir -p /srv/logs/`  
`sudo chown :ops /srv/logs/`  
`sudo chmod 770 /srv/logs/`  
`sudo setfacl -m g:qateam:r /srv/logs/`  
`sudo setfacl -m g:devteam:r /srv/logs/`  

### 3.3 Проверьте, нужно ли использовать бит SGID на /srv/project/, чтобы новые файлы наследовали группу.
`sudo chmod g+s projects/`  

### 3.4 Установите или настройте Sticky bit в каком-либо общем каталоге (например, /tmp/sharedtest/), чтобы все могли записывать файлы, но удалять их мог только владелец или root.
`sudo mkdir /tmp/sharedtest/`  
`sudo chmod 1757 /tmp/sharedtest/`  

## 4. Расширенные списки ACL (если требуется)
### 4.1 Допустим, один из разработчиков (alex) должен иметь расширенное право (rw) на папку /srv/logs/app1/, чтобы самостоятельно анализировать отдельные логи, а остальные разработчики — только чтение.
`sudo mkdir /srv/logs/app1/`  
`sudo chown :ops /srv/logs/app1/`  
`sudo chmod 775 /srv/logs/app1/`  

### 4.2 Используйте setfacl и getfacl, чтобы дать alex (а не всей группе devteam) дополнительные права на эти логи.
`sudo setfacl -m u:alex:rw /srv/logs/app1/`  

### 4.3 Убедитесь, что маска (mask) не обрезает нужные биты.
```bash
sudo getfacl /srv/logs/app1/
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

## 5. Сервисные аккаунты и безопасность
### 5.1 Создайте системного пользователя nginx с UID < 1000, без полноценной оболочки (shell /usr/sbin/nologin или /bin/false).
`sudo useradd -u 980 -M -r -s /usr/sbin/nologinrdel nginx`

### 5.2 Настройте права на /var/www/ (или /srv/www/), чтобы nginx мог читать файлы сайта, но не давать полный доступ другим группам/пользователям.
`sudo mkdir /srv/www/`

### 5.3 (Опционально) Если хотите углубиться — создайте сервисного пользователя для ещё одного сервиса (например, jenkins).
`sudo useradd -u 981 -M -r -s /usr/sbin/nologin jenkins`

## 6. root и sudo
### 6.1 Запретите прямой SSH-вход для root (если используете облако или SSH).
-

### 6.2 Настройте sudoers, чтобы:
- charlie (из ops) мог перезапускать некоторые сервисы (например, systemctl - restart nginx).  
- bob (из qateam) мог использовать sudo только для чтения /var/log/secure (или auth.log).  
- alice (из devteam) мог выполнять все команды от root (ALL), но с вводом пароля.  
- (Опционально) Возможно, настроить ограничение, чтобы alex мог редактировать один-единственный конфигурационный файл, но не имел доступа к остальному.  
```bash
charlie ALL=(ALL) NOPASSWD: /bin/systemctl restart nginx
bob	ALL=(ALL) NOPASSWD: /bin/cat /var/log/secure, /bin/cat /var/log/auth.log
alice	ALL=(ALL) ALL
alex	ALL=(ALL) sudoedit /etc/nginx/nginx.conf
```

## 7. umask и создание файлов
### 7.1 Задайте umask 027 или 002 (в зависимости от вашей политики), чтобы по умолчанию новые файлы имели ограниченные права.
`umask 027`

### 7.2 Проверьте, какие права при этом получают созданные файлы (создайте тестовый файл).
```bash
ubuntu@vm1:~$ umask 027
ubuntu@vm1:~$ touch file
ubuntu@vm1:~$ ls -l | grep file
-rw-r-----  1 ubuntu ubuntu    0 Sep 28 22:22 file
```

### 7.3 (Опционально) Пропишите установку umask в /etc/profile или ~/.bashrc, чтобы сделать её постоянной.
```bash
ubuntu@vm1:~$ umask 002
ubuntu@vm1:~$ umask
0002
ubuntu@vm1:~$ source ~/.bashrc 
ubuntu@vm1:~$ umask
0027
```

## 8. Автоматизация массового онбординга (бонус)
### 8.1 Напишите небольшой скрипт (на Bash, Python или Ansible-playbook), который создаёт нескольких новых пользователей (например, devuser1, devuser2) и добавляет их в группу devteam.

### 8.2 Сгенерируйте временные пароли или SSH-ключи, выведите их на экран (или сохраните в файл).
### 8.3 Убедитесь, что при первом входе пользователям предлагается сменить пароль (passwd -e <user> или chage -d 0 <user>).
```bash
ubuntu@vm1:~$ sudo ./onboarding.sh 
User devuser1 with group devteam has been created
User devuser2 with group devteam has been created
Passwords were save at ./user_passwords.txt
ubuntu@vm1:~$ cat ./user_passwords.txt 
devuser1 : fOU3oQbobaq1Uvx4
devuser2 : cZ3Ep2kdUVmdwx38
ubuntu@vm1:~$ su devuser1
Password: 
You are required to change your password immediately (administrator enforced).
Changing password for devuser1.
```  

Script:  
```bash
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
```  

## 9. Логи и аудит
### 9.1 Проверьте журнал /var/log/auth.log (Debian/Ubuntu) или /var/log/secure (RHEL/CentOS), чтобы увидеть записи о входах и использовании sudo.
```bash
ubuntu@vm1:~$ tail /var/log/auth.log
2025-09-28T22:58:16.730083+07:00 vm1 sudo: pam_unix(sudo:session): session opened for user root(uid=0) by ubuntu(uid=0)
2025-09-28T22:58:16.822334+07:00 vm1 chpasswd[2002]: pam_unix(chpasswd:chauthtok): password changed for devuser2
2025-09-28T22:58:16.831216+07:00 vm1 sudo: pam_unix(sudo:session): session closed for user root
2025-09-28T22:58:16.855543+07:00 vm1 sudo:     root : TTY=pts/1 ; PWD=/home/ubuntu ; USER=root ; COMMAND=/usr/bin/chage -d 0 devuser2
2025-09-28T22:58:16.858064+07:00 vm1 sudo: pam_unix(sudo:session): session opened for user root(uid=0) by ubuntu(uid=0)
2025-09-28T22:58:17.121747+07:00 vm1 chage[2007]: changed password expiry for devuser2
2025-09-28T22:58:17.124162+07:00 vm1 sudo: pam_unix(sudo:session): session closed for user root
2025-09-28T22:58:17.137951+07:00 vm1 sudo: pam_unix(sudo:session): session closed for user root
2025-09-28T22:58:56.386709+07:00 vm1 su: pam_unix(su:account): expired password for user devuser1 (root enforced)
2025-09-28T22:59:13.846812+07:00 vm1 su[2015]: FAILED SU (to devuser1) ubuntu on pts/0
```

### 9.2 Используйте команду last для просмотра последних сеансов.
```bash
ubuntu@vm1:~$ last
ubuntu   pts/0        10.164.30.1      Sun Sep 28 21:09   still logged in
reboot   system boot  6.8.0-83-generic Sun Sep 28 21:09   still running
ubuntu   pts/0        10.164.30.1      Sun Sep 28 19:33 - 19:34  (00:00)
ubuntu   pts/0        10.164.30.1      Sun Sep 28 17:35 - 19:33  (01:58)
reboot   system boot  6.8.0-79-generic Sun Sep 28 17:34 - 19:34  (01:59)
ubuntu   pts/0        10.164.30.1      Sat Sep 20 16:31 - 16:58  (00:26)
reboot   system boot  6.8.0-79-generic Sat Sep 20 16:31 - 16:58  (00:26)
ubuntu   pts/0        10.164.30.1      Sat Sep 20 13:33 - 13:42  (00:08)
reboot   system boot  6.8.0-79-generic Sat Sep 20 13:33 - 13:42  (00:09)
ubuntu   pts/0        10.164.30.1      Wed Sep 17 15:12 - 18:26  (03:14)
reboot   system boot  6.8.0-79-generic Wed Sep 17 15:11 - 18:26  (03:14)
ubuntu   pts/0        10.164.30.1      Tue Sep 16 16:30 - 19:49  (03:19)
reboot   system boot  6.8.0-79-generic Tue Sep 16 16:29 - 19:50  (03:20)
ubuntu   pts/1        10.164.30.1      Mon Sep 15 15:11 - 16:27  (01:15)
ubuntu   pts/0        10.164.30.1      Mon Sep 15 14:59 - 15:50  (00:50)
reboot   system boot  6.8.0-79-generic Mon Sep 15 14:59 - 16:27  (01:28)
ubuntu   pts/0        10.164.30.1      Sun Sep 14 16:00 - 16:42  (00:42)
reboot   system boot  6.8.0-79-generic Sun Sep 14 15:59 - 16:43  (00:43)
ubuntu   pts/0        10.164.30.1      Sat Sep 13 16:30 - 18:50  (02:19)
reboot   system boot  6.8.0-79-generic Sat Sep 13 16:28 - 18:50  (02:21)
ubuntu   pts/0        10.164.30.1      Fri Sep 12 16:32 - 20:01  (03:29)
reboot   system boot  6.8.0-79-generic Fri Sep 12 16:31 - 20:02  (03:30)
ubuntu   pts/0        10.164.30.1      Wed Sep 10 11:55 - 18:12  (06:16)
reboot   system boot  6.8.0-79-generic Wed Sep 10 11:55 - 18:12  (06:16)
ubuntu   pts/0        10.164.30.1      Wed Sep 10 09:58 - 11:18  (01:20)
reboot   system boot  6.8.0-79-generic Wed Sep 10 09:57 - 11:19  (01:21)
ubuntu   pts/0        10.164.30.1      Tue Sep  9 19:23 - 20:20  (00:56)
reboot   system boot  6.8.0-79-generic Tue Sep  9 19:19 - 20:20  (01:01)
ubuntu   pts/0        10.164.30.1      Mon Sep  8 16:27 - 22:00  (05:32)
reboot   system boot  6.8.0-79-generic Mon Sep  8 16:03 - 22:00  (05:57)
ubuntu   pts/0        10.164.30.1      Sat Sep  6 10:58 - 14:12  (03:13)
reboot   system boot  6.8.0-79-generic Sat Sep  6 10:58 - 14:12  (03:14)
ubuntu   pts/0        10.164.30.1      Fri Sep  5 18:59 - 22:35  (03:36)
reboot   system boot  6.8.0-79-generic Fri Sep  5 18:58 - 22:36  (03:37)
ubuntu   pts/0        10.164.30.1      Wed Sep  3 17:06 - 19:10  (02:03)
ubuntu   pts/0        10.164.30.1      Wed Sep  3 15:55 - 17:06  (01:10)
reboot   system boot  6.8.0-79-generic Wed Sep  3 15:54 - 19:10  (03:15)
ubuntu   pts/0        10.164.30.1      Tue Sep  2 13:44 - 14:03  (00:18)
ubuntu   pts/0        10.164.30.1      Tue Sep  2 07:44 - 13:41  (05:56)
reboot   system boot  6.8.0-79-generic Tue Sep  2 07:42 - 14:03  (06:20)
ubuntu   pts/0        10.164.30.1      Mon Sep  1 11:17 - 22:06  (10:49)
reboot   system boot  6.8.0-79-generic Mon Sep  1 11:16 - 22:06  (10:50)
ubuntu   pts/0        10.164.30.1      Mon Sep  1 00:59 - 02:54  (01:55)
reboot   system boot  6.8.0-79-generic Mon Sep  1 00:58 - 02:54  (01:55)
ubuntu   pts/0        10.164.30.1      Mon Sep  1 00:56 - 00:57  (00:00)
reboot   system boot  6.8.0-79-generic Mon Sep  1 00:56 - 00:57  (00:01)
ubuntu   pts/0        10.164.30.1      Mon Sep  1 00:53 - 00:54  (00:00)
ubuntu   pts/0        10.164.30.1      Sat Aug 30 22:44 - 02:38  (03:53)
ubuntu   pts/0        10.164.30.1      Fri Aug 29 21:48 - 21:50  (00:01)
ubuntu   pts/0        10.164.30.1      Fri Aug 29 21:24 - 21:25  (00:00)
ubuntu   pts/0        10.164.30.1      Fri Aug 29 17:47 - 21:23  (03:36)
reboot   system boot  6.8.0-79-generic Fri Aug 29 17:46 - 00:55 (2+07:09)
ubuntu   pts/0        10.164.30.1      Thu Aug 28 09:28 - 20:07  (10:39)
reboot   system boot  6.8.0-79-generic Thu Aug 28 09:17 - 20:08  (10:50)
ubuntu   pts/0        10.164.30.1      Wed Aug 27 12:42 - 21:54  (09:11)
ubuntu   pts/0        10.164.30.1      Wed Aug 27 12:42 - 12:42  (00:00)
ubuntu   pts/0        10.164.30.1      Wed Aug 27 12:41 - 12:41  (00:00)
ubuntu   pts/0        10.164.30.1      Wed Aug 27 12:40 - 12:41  (00:00)
ubuntu   pts/0        10.164.30.1      Wed Aug 27 12:39 - 12:40  (00:00)
ubuntu   pts/0        10.164.30.1      Wed Aug 27 12:37 - 12:38  (00:01)
ubuntu   pts/0        10.164.30.1      Wed Aug 27 12:37 - 12:37  (00:00)
ubuntu   pts/0        10.164.30.1      Wed Aug 27 12:33 - 12:35  (00:01)
reboot   system boot  6.8.0-71-generic Wed Aug 27 12:30 - 21:54  (09:24)

wtmp begins Wed Aug 27 12:30:33 2025
```  

### 9.3 (Опционально) Включите и настройте auditd, чтобы логировать операции чтения/записи в /srv/logs/ или /etc/passwd — на ваш выбор. Убедитесь, что auditd фиксирует события и выводит их через ausearch или ausearch -f.
`sudo apt install auditd -y`  
```bash
ubuntu@vm1:~$ sudo auditctl -w /srv/logs -p rwxa -k logs_monitor
ubuntu@vm1:~$ sudo ausearch -f /srv/logs
----
time->Sun Sep 28 23:13:44 2025
type=PROCTITLE msg=audit(1759076024.526:195): proctitle=617564697463746C002D77002F7372762F6C6F6773002D700072777861002D6B007061737377645F6D6F6E69746F72
type=PATH msg=audit(1759076024.526:195): item=0 name="/srv/logs" inode=524291 dev=08:01 mode=040770 ouid=0 ogid=1003 rdev=00:00 nametype=NORMAL cap_fp=0 cap_fi=0 cap_fe=0 cap_fver=0 cap_frootid=0
type=CWD msg=audit(1759076024.526:195): cwd="/home/ubuntu"
type=SOCKADDR msg=audit(1759076024.526:195): saddr=100000000000000000000000
type=SYSCALL msg=audit(1759076024.526:195): arch=c000003e syscall=44 success=yes exit=1080 a0=4 a1=7ffd44b8df40 a2=438 a3=0 items=1 ppid=2419 pid=2420 auid=1000 uid=0 gid=0 euid=0 suid=0 fsuid=0 egid=0 sgid=0 fsgid=0 tty=pts1 ses=3 comm="auditctl" exe="/usr/sbin/auditctl" subj=unconfined key=(null)
type=CONFIG_CHANGE msg=audit(1759076024.526:195): auid=1000 ses=3 subj=unconfined op=add_rule key="passwd_monitor" list=4 res=1

```  

## 10. Подтверждение выполнения
### 10.1 Проверьте, что все пользователи могут логиниться и получать доступ к нужным им каталогам.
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

### 10.2 Удостоверьтесь, что bob (QA) не может случайно удалять файлы разработчиков, что sticky bit установлен там, где нужно.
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

### 10.3 Проведите тест: под charlie (ops) выполните sudo systemctl restart nginx (если у вас установлен nginx), чтобы убедиться, что работает настройка.
```bash
charlie@vm1:/srv$ sudo systemctl restart nginx
Failed to restart nginx.service: Unit nginx.service not found.
```

### 10.4 Для ACL: откройте getfacl на /srv/logs/app1/ и убедитесь, что alex действительно имеет там права rw.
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
