# Winter 0.1.2 — выпуск с телефона

Пакет подготовлен для **reikotokoeko-cyber/roblo**. Пока в GitHub нет файлов и зелёной сборки, ключ не создавай. Открывай ссылки в браузере. Если меню скрыто, включи «Версия для ПК».

## Один раз

1. В [GitHub Apps](https://github.com/settings/installations) под новым аккаунтом открой **ChatGPT Codex Connector → Configure → Only select repositories → roblo → Save**. Если приложения нет, [установи его](https://github.com/apps/chatgpt-codex-connector/installations/select_target). Если оно уже выбрано, проверь подключённый аккаунт в ChatGPT → Настройки → Приложения → GitHub.
2. После переноса файлов открой [Actions](https://github.com/reikotokoeko-cyber/roblo/actions). Дождись зелёного **Winter CI**. В [Branches](https://github.com/reikotokoeko-cyber/roblo/settings/branches) защити ветку **main**. Включи проверку **Winter tests**. Запрети принудительную перезапись и удаление ветки.
3. В [Environments](https://github.com/reikotokoeko-cyber/roblo/settings/environments) создай **roblox-playtest**. В **Deployment branches and tags** разреши только ветку **main**, без тегов. В **Required reviewers** выбери себя. Для самостоятельного подтверждения оставь **Prevent self-review** выключенным. Отключи обход правил администратором.
4. После проверки кода в main лично создай [ключ Roblox](https://create.roblox.com/dashboard/credentials?activeTab=ApiKeysTab) от аккаунта владельца. Разреши только **479640632 → universe → publish**. Укажи срок до завтра. В окружении **roblox-playtest → Environment secrets → Add secret** сохрани его как **ROBLOX_PUBLISH_KEY**. Ключ вводится только там. Не отправляй его в чат, в поля запуска или в файлы.

## Выпустить 0.1.2

1. В [истории плейса](https://create.roblox.com/dashboard/creations/experiences/479640632/places/1168568393/version-history) проверь активную **№7**. В Creator Hub проверь закрытый **Playtest** и резервную копию. Если уже опубликована другая версия или игра открыта, остановись.
2. [Winter Playtest](https://github.com/reikotokoeko-cyber/roblo/actions/workflows/playtest.yml) → **Run workflow** → **main**. Введи **0.1.2** и **7**. Подтверди флажок и запусти один раз.
3. После зелёных тестов сверь SHA-256 карты в Summary с файлом SHA256SUMS. Ещё раз проверь доступ и №7. Только затем нажми **Review deployments → roblox-playtest → Approve and deploy**.
4. Сверь новый номер в истории Roblox и зайди в новый сервер. В игре открой **Лагерь → Проверка и фото**. Проверь Winter 0.1.2, назначение, древесину, палатку и повторный вход. Отзови использованный ключ в Roblox и удали секрет из окружения.

**При ошибке или отсутствии номера не жми Re-run и не запускай загрузчик.** Сначала проверь историю. Откат карты не откатывает сохранения. Для следующего выпуска потребуется новый проверенный номер, контрольная сумма и действующий ключ.

[Подробности о защите и проверках в репозитории](https://github.com/reikotokoeko-cyber/roblo/blob/main/ci/README.md) появятся после переноса.
