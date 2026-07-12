# Домашнее задание к занятию «Механизмы идентификации, аутентификации, авторизации и безопасного хранения данных о пользователях»- Михалёв Сергей

## Задание аутентификация по сертификатам X.509

#### Часть 1. Создание сертификатов и ключей.

<details>
<summary>Описание</summary>

Вы настроите аутентификацию клиентов по сертификатам X.509 на nginx. Вместо nginx можно использовать любой web-сервер, в том числе самописный или встроенный в целевое приложение.

Для повторения теории по сертификатам и цепочкам доверия пересмотрите лекции 1 и 2.

### Этапы выполнения

#### Часть 1. Создание сертификатов и ключей.

1\. Сначала создайте приватный ключ для Certificate Authority, с помощью которых затем создадите сертификат для сервера и подпишите все клиентские запросы сертификатов.

```shell
openssl genrsa -aes256 -out ca.key 4096
```

2\. Создайте CA certificate.

```shell
openssl req -new -x509 -sha256 -days 4096 -key ca.key -out ca.crt \
-subj "/C=RU/ST=Moscow/L=Moscow/O=Netology/OU=Security/CN=netology.local"
```

3\. Проверьте информацию о сертификате.

```shell
openssl x509 -in ca.crt -noout -text
```

4\. Создайте ключ для сервера и запрос на сертификат для использования HTTPS.

```shell
openssl genrsa -out server.key 4096
```

```shell
openssl req -new -key server.key -out server.csr \
-subj "/C=RU/ST=Moscow/L=Moscow/O=Security/OU=Security/CN=netology.local" \
-addext "subjectAltName = DNS:netology.local"
```

5\. Проверьте информацию о запросе.

```shell
openssl req -in server.csr -text -verify -noout
```

6\. Подпишите запрос и выдайте сертификат серверу.

```shell
openssl x509 -req -sha256 -days 4096 -in server.csr -CA ca.crt -CAkey ca.key -set_serial 01 -out server.crt -extfile <(printf "subjectAltName=DNS:netology.local")
```

7\. Создайте ключ и запрос на подпись сертификата для каждого клиента. 

```shell
openssl genrsa -aes256 -out client.key 4096
```

```shell
openssl req -new -key client.key -out client.csr \
-subj "/C=RU/ST=Moscow/L=Moscow/O=Netology/OU=Security/CN=student/emailAddress=student@netology.local"
```

8\. Проверьте информацию о запросе.

```shell
openssl req -in client.csr -text -verify -noout
```

9\. Подпишите запрос и выдайте сертификат клиенту на 1 день.

```shell
openssl x509 -req -sha256 -days 1 -in client.csr -CA ca.crt -CAkey ca.key -set_serial 02 -out client.crt
```

10\. Проверьте информацию о сертификате.

```shell
openssl x509 -in client.crt -noout -text
```

11\. Экспортируйте сертификат в формат PFX для установки в браузер.

```shell
openssl pkcs12 -export -out client.pfx -inkey client.key -in client.crt -certfile ca.crt
```
</details>

<details>
<summary>Выполнение</summary>

Часть 1. Создание сертификатов и ключей.

1. Сначала создайте приватный ключ для Certificate Authority

![alt text](pic/hw/image-1.png)

2. Создайте CA certificate.

![alt text](pic/hw/image.png)

3. Создайте ключ для сервера и запрос на сертификат для использования HTTPS.

![alt text](pic/hw/image-2.png)

4. Подпишите запрос и выдайте сертификат серверу.

![alt text](pic/hw/image-3.png)

5. Создайте ключ и запрос на подпись сертификата для каждого клиента.

![alt text](pic/hw/image-4.png)

6. Подпишите запрос и выдайте сертификат клиенту на 1 день.

![alt text](pic/hw/image-5.png)

7. Экспортируйте сертификат в формат PFX для установки в браузер.

![alt text](pic/hw/image-6.png)

</details>

#### Часть 2. Настройка nginx.

<details>
<summary>Готовая конфигурация nginx.</summary>

```text
http {
    include /etc/nginx/mime.types;
    default_type application/octet-stream;

    log_format main '$remote_addr [$ssl_client_s_dn] - $remote_user [$time_local] "$request" '
                    '$status $body_bytes_sent "$http_referer" '
                    '"$http_user_agent" "$http_x_forwarded_for"';

    access_log /var/log/nginx/access.log main;

    sendfile on;
    keepalive_timeout 65;
    include /etc/nginx/conf.d/*.conf;

    server {
        # имя нашего сервера
        server_name netology.local;

        # слушаем на 443 порту
        listen 443 ssl;
        listen [::]:443 ssl;
        # пути к сертификату и ключу
        ssl_certificate /etc/nginx/certs/server.crt;
        ssl_certificate_key /etc/nginx/certs/server.key;
        # какие протоколы поддерживаем
        ssl_protocols TLSv1.3;
        
        # путь к CA
        ssl_client_certificate /etc/nginx/certs/ca.crt;
        # включение верификации
        ssl_verify_client on;

        # где искать файлы, выдаваемые пользователю
        root /var/www/html;

        # какой файл выдавать по умолчанию
        index index.html index.htm index.nginx-debian.html;

        location / {
            try_files $uri $uri/ =404; 
        }     
    }

    server {
        server_name netology.local;

        if ($host = netology.local) {
            return 301 https://$host$request_uri;
        }

        listen 80;
        listen [::]:80;

        return 404;
    }
}
```

**Важно**: вам нужно целиком заменить содержимое секции `http {}` в `/etc/nginx/nginx.conf` на то, что дано выше.

</details>


<details>
<summary>Выполнение</summary>

![nginx](pic/hw/image-7.png)

![sertificates](pic/hw/image-8.png)


</details>

#### Часть 3. Настройка Google Chrome.

<details>
<summary>Описание</summary>

1\. В /etc/hosts пропишите строку.

```text
127.0.0.1 netology.local
```
* В Windows файл hosts расположен в каталоге `C:Windows\system32\drivers\etc`
  
2\. В адресной строке Google Chrome вбейте адрес `chrome://settings/certificates`, и вы попадёте на страницу, как на скрине.

![](pic/01.png)

3\. Импортируйте файл client.pfx с помощью кнопки Import.

![](pic/02.png)

4\. Перейдите на вкладку Authorities, найдите org-Netology и выберите в меню пункт Edit.

![](pic/03.png)

5\. Поставьте флажок, как на скриншоте.

![](pic/04.png)

6\. Перейдите по адресу https://netology.local. Убедитесь, что вам предлагают выбрать клиентский сертификат и в строке
подключений нет никаких предупреждений о неправильно установленном сертификате.

![](pic/05.png)

7\. Зайдите в настройки сертификата.

![](pic/06.png)

8\. Сделайте скриншот информации о сертификате.

![](pic/07.png)

9\. Удалите клиентский сертификат — вкладка Your certificates. Перезапустите браузер и убедитесь, что получите ошибку, как на скрине.

![](pic/08.png)

</details>

<details>
<summary>Выполнение</summary>

hosts настроен

После настройки получаем защтщённое соединение

![HTTPS-однако](pic/hw/image-11.png)

После удаления сертификата- всё грустно.

![hosts](pic/hw/image-9.png)

</details>

## Результат

1. Ссылки на файлы:

* [client.pfx](certificates/client.pfx)
* [ca.crt](certificates/ca.crt)
* [server.crt](certificates/server.crt)
* Пароль: `Passwd_1234567890`

2. Скришот  информации о сертификате

![sertificate is valid](pic/hw/image-12.png)

