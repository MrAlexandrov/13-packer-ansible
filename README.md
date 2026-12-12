# Практическая работа №13

Образ Ubuntu с Flask и Nginx собран с помощью Packer и Ansible на Mac с Apple Silicon. Для сборки используется QEMU, для запуска ВМ - Lima.

Нужны QEMU, Lima, Packer и Ansible. Команды выполнялись в папке проекта на Mac.

## Сборка образа

Создание отдельного SSH-ключ для временной сборочной ВМ

```sh
mkdir -p .local
chmod 700 .local
ssh-keygen -t ed25519 -N '' -f .local/build_ed25519
export PKR_VAR_firmware_dir="$(brew --prefix qemu)/share/qemu"
packer init .
packer validate .
packer build .
```

Образ был сохранён в `artifacts/pr13-arm64.qcow2`. Для новой сборки каталог `artifacts` должен отсутствовать. SHA-256 образа, собранного 12 декабря 2026 года: `1d0226a1ac7a8442d581b26d2e0d6c875c18f71525442ec03480c17f35f6067e`.

## Создание ВМ и запуск приложения

```sh
export IMAGE_PATH="$PWD/artifacts/pr13-arm64.qcow2"
export LIMA_HOME="$HOME/.lima-pr13"
mkdir -p -m 700 "$LIMA_HOME"
ansible-playbook -i inventory.yml deploy.yml
```

## Проверка

```sh
limactl list
curl -i http://127.0.0.1:18080/
```

Ожидаются одна работающая ВМ `pr13`, `HTTP 200` и текст `PR13 | Maxim Alexandrov | group 251`. Порт 18080 на Mac перенаправлен на порт 80 ВМ, где Nginx проксирует запросы к Gunicorn.

Проверка автозапуска после перезагрузки:

```sh
ssh -F "$LIMA_HOME/pr13/ssh.config" lima-pr13 cat /proc/sys/kernel/random/boot_id
limactl restart --tty=false pr13
ssh -F "$LIMA_HOME/pr13/ssh.config" lima-pr13 cat /proc/sys/kernel/random/boot_id
curl -i http://127.0.0.1:18080/
```

`boot_id` должен изменился, страница открылась до повторного запуска плейбука. После этого с помощью `ansible-playbook -i inventory.yml deploy.yml` можно убедиться, что создание ВМ пропущено и в итогах `changed=0` и `failed=0`.

Команда для остановки: `limactl stop pr13`.

## Результаты

Сборка образа:

```text
default : ok=11 changed=8 unreachable=0 failed=0
Build 'qemu.noble' finished after 6 minutes 17 seconds.
VM files in directory: artifacts
```

После перезагрузки изменился `boot_id`, а страница приложения открылась без повторного запуска плейбука:

```text
До:    b28b59ac-0b65-4b81-a04e-283657ce14c4
После: 71a17517-8e3e-47ed-b61e-e8596bcaa363

HTTP/1.1 200 OK
Server: nginx/1.24.0 (Ubuntu)

PR13 | Maxim Alexandrov | group 251
```

При повторном запуске создание ВМ было пропущено:

```text
TASK [Создать pr13 из выбранного образа]
skipping: [localhost]

PLAY RECAP
lima-pr13 : ok=3 changed=0 unreachable=0 failed=0
localhost : ok=6 changed=0 unreachable=0 failed=0 skipped=2
```
