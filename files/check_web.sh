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
