# Домашнее задание к занятию 1 «Disaster recovery и Keepalived» - Мешков Сергей

---

## Задание 1

**Дана схема для Cisco Packet Tracer, рассматриваемая в лекции. На данной схеме уже настроено отслеживание интерфейсов маршрутизаторов Gi0/1 (для нулевой группы). Необходимо аналогично настроить отслеживание состояния интерфейсов Gi0/0 (для первой группы).**

### Выполненные этапы:

1. **Анализ существующей схемы:**
   - Топология: два маршрутизатора (R1, R2), два коммутатора, PC0 и Server0
   - Сеть 192.168.0.0/24 (интерфейсы Gi0/0): HSRP группа 0 с VIP 192.168.0.1
   - Сеть 192.168.1.0/24 (интерфейсы Gi0/1): HSRP группа 1 с VIP 192.168.1.1
   - Начальное состояние: R1 - Active для группы 0, R2 - Active для группы 1

2. **Настройка отслеживания интерфейсов Gi0/0 для группы 1:**
   - Цель: при падении интерфейса Gi0/0 на активном маршрутизаторе, VIP 192.168.1.1 должен перейти на резервный

3. **Конфигурация R1 (резервный для группы 1):**
```cisco
interface GigabitEthernet0/1
standby version 2
standby 1 ip 192.168.1.1
standby 1 priority 95
standby 1 preempt
standby 1 track GigabitEthernet0/0
```
4. **Конфигурация R2 (активный для группы 1):**
```cisco
interface GigabitEthernet0/1
standby version 2
standby 1 ip 192.168.1.1
standby 1 preempt
standby 1 track GigabitEthernet0/0
```
5. **Логика работы:**
   - Приоритет R2 в группе 1: 100 (по умолчанию)
   - Приоритет R1 в группе 1: 95
   - При падении Gi0/0 на R2: приоритет уменьшается на 10 = 90
   - 95 > 90 → R1 становится Active для группы 1

6. **Проверка корректности:**
   - Запущен ping между PC0 (192.168.0.250) и Server0 (192.168.1.50)
   - Разорван кабель между R2 и Switch0 (интерфейс Gi0/0 на R2)
   - Наблюдение перехода VIP 192.168.1.1 на R1

### Файлы для задания 1:
- [schema.pkt](files/schema.pkt) - итоговая схема Cisco Packet Tracer
### Скриншоты:
![Схема сети](img/schema-topology.png) - Общая схема сети с настройками HSRP
![Проверка HSRP](img/hsrp-status.png) - Статус HSRP групп после настройки

---
## Задание 2

**Запустите две виртуальные машины Linux, установите и настройте сервис Keepalived как в лекции, используя пример конфигурационного файла.**

### Выполненные этапы:

1. **Подготовка инфраструктуры:**
   - Создано 3 виртуальные машины в VirtualBox
   - Основная VM (Ubuntu Desktop): 192.168.100.30 (NAT + Internal)
   - Master (Ubuntu Server): 192.168.100.10 (Internal)
   - Backup (Ubuntu Server): 192.168.100.20 (Internal)
   - Настроена внутренняя сеть `keepalived-net` (192.168.100.0/24)

2. **Настройка сети на master и backup:**

bash
```bash
sudo nano /etc/netplan/01-netcfg.yaml
sudo netplan apply
```

yaml
```yaml
network:
  version: 2
  ethernets:
    enp0s8:
      addresses: [192.168.100.10/24]  # На backup: 192.168.100.20/24
      routes:
        - to: 0.0.0.0/0
          via: 192.168.100.30
      nameservers:
        addresses: [8.8.8.8, 8.8.4.4]
```
bash
```bash
sudo apt update
sudo apt install -y keepalived nginx

echo "<h1>MASTER Server - 192.168.100.10</h1>" | sudo tee /var/www/html/index.html
# На backup: echo "<h1>BACKUP Server - 192.168.100.20</h1>" | sudo tee /var/www/html/index.html

sudo systemctl start nginx
sudo systemctl enable nginx
```

4. **Настройка веб-сервера на двух виртуальных машинах:**
   - Установлен nginx на обе машины
   - Созданы разные index.html для идентификации
   - Веб-сервер работает на стандартном порту 80

5. **Bash-скрипт для проверки доступности порта и файла index.html:**
   - Установлен nginx на обе машины
   - Созданы разные index.html для идентификации
   - Веб-сервер работает на стандартном порту 80

bash
```bash
sudo nano /usr/local/bin/check_web.sh
```
bash
```bash
#!/bin/bash

# Проверка доступности порта 80
if ! nc -z -w 2 localhost 80; then
    echo "Port 80 is not accessible"
    exit 1
fi

# Проверка существования index.html
if [ ! -f /var/www/html/index.html ]; then
    echo "index.html does not exist"
    exit 1
fi

# Проверка, что nginx отвечает с правильным содержимым
if ! curl -s --max-time 3 http://localhost | grep -q "Server"; then
    echo "Web server is not responding correctly"
    exit 1
fi

exit 0
```
bash
```bash
sudo chmod +x /usr/local/bin/check_web.sh
```
6. **Настройка Keepalived с секцией vrrp_script:**
   - Установлен nginx на обе машины
   - Созданы разные index.html для идентификации
   - Веб-сервер работает на стандартном порту 80
bash
```bash
sudo nano /etc/keepalived/keepalived.conf
```
На MASTER (192.168.100.10) и на BACKUP (192.168.100.20):
```bash
vrrp_script check_web {
    script "/usr/local/bin/check_web.sh"
    interval 3
    timeout 2
    rise 2
    fall 2
}

vrrp_instance VI_1 {
    state MASTER #на бэкап ноде BACKUP
    interface enp0s8
    virtual_router_id 15
    priority 100 #на бэкап ноде 50
    advert_int 1

    virtual_ipaddress {
        192.168.100.15/24
    }

    track_script {
        check_web
    }
}
```
6. **Демонстрация переезда плавающего IP при недоступности порта или файла index.html:**
   - Виртуальный IP: 192.168.100.15
   - Скрипт выполняется каждые 3 секунды (interval 3)
   - При возврате скриптом кода отличного от нуля → переход VIP на другой сервер

### Проверка работы:

**Проверка нормальной работы (VIP на master):**

```bash
curl 192.168.100.15
# Вывод: <h1>MASTER Server - 192.168.100.10</h1>
```
**Тест 1: Остановка nginx на master:**
```bash
# На master
sudo systemctl stop nginx

# Через 6-9 секунд с основной VM
curl 192.168.100.15
# Вывод: <h1>BACKUP Server - 192.168.100.20</h1>
```
**Тест 2: Удаление index.html на master (если nginx запущен):**
```bash
# На master
sudo rm /var/www/html/index.html

# Через 6 секунд с основной VM
curl 192.168.100.15
# Вывод: <h1>BACKUP Server - 192.168.100.20</h1>
```
**Тест 3: Восстановление master:**
```bash
# На master
sudo systemctl start nginx
echo "<h1>MASTER Server - 192.168.100.10</h1>" | sudo tee /var/www/html/index.html

# Через 6-9 секунд VIP возвращается на master
curl 192.168.100.15
# Вывод: <h1>MASTER Server - 192.168.100.10</h1>
```
### Файлы для задания 2:
- [`check_web.sh`](files/check_web.sh) - bash-скрипт проверки веб-сервера
- [`keepalived-master.conf`](files/keepalived-master.conf) - конфигурация Keepalived для master
- [`keepalived-backup.conf`](files/keepalived-backup.conf) - конфигурация Keepalived для backup

### Скриншоты:

![Нормальная работа](img/vip-on-master.png) - Виртуальный IP на master (нормальная работа)

![Failover на backup](img/vip-on-backup.png) - Виртуальный IP переехал на backup после остановки nginx

![Логи Keepalived на master](img/keepalived-logs-master.png) - Логи Keepalived на сервере master (команда: `sudo journalctl -u keepalived --no-pager -n 30`)

![Логи Keepalived на backup](img/keepalived-logs-backup.png) - Логи Keepalived на сервере backup (команда: `sudo journalctl -u keepalived --no-pager -n 30`)

---
## Автор
- **Студент**: Мешков Сергей
- **Курс**: Netology, DevOps
- **Дата выполнения**: Декабрь 2025
