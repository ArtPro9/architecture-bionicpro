# BionicPRO: Сервис отчётности

Микросервисная платформа для формирования отчётов с аутентификацией через Keycloak, ETL-конвейером на Apache Airflow и хранением данных в PostgreSQL.

## Архитектура

Система включает следующие компоненты:

- **Frontend**: React-приложение для просмотра отчётов
- **Backend API**: Сервис на Express.js, предоставляющий конечные точки отчётов с аутентификацией Keycloak
- **Airflow ETL**: Планировщик данных, извлекающий CRM и телеметрию в витрину отчётности
- **Keycloak**: Управление идентификацией и доступом (OIDC с PKCE)
- **PostgreSQL**: Базы данных для метаданных Airflow, отчётов и Keycloak

Поток данных:
```
CRM CSV → Data Lake (CSV) → Airflow DAG → Витрина отчётов → API → Frontend
```

## Быстрый старт

### Требования
- Docker и Docker Compose
- Make (опционально)

### Запуск всех сервисов

```bash
docker-compose up -d
```

### Настройка подключения Airflow к базе данных

После запуска Airflow добавьте соединение с PostgreSQL:

```bash
docker exec architecture-bionicpro-airflow-scheduler-1 airflow connections add reports_postgres --conn-type postgres --conn-host reports_db --conn-port 5432 --conn-login reports_user  --conn-password reports_password  --conn-schema reports_db
```

Или через веб-интерфейс Airflow по адресу http://localhost:8081 (логин: admin, пароль: admin).

### Настройка пользователей Keycloak

Выполните скрипт для создания тестовых пользователей и назначения роли `prothetic_user`:

```bash
./setup_keycloak.sh
```

**Учётные данные тестовых пользователей** (email / пароль):

- `semen.ivanov@techpro.ru` / `password123`
- `olga.smirnova@techpro.ru` / `password123`
- `nikolai.kuznetsov@techpro.ru` / `password123`
- `tatiana.pavlova@techpro.ru` / `password123`
- `mikhail.sinitsyn@techpro.ru` / `password123`

Все эти пользователи обладают ролью `prothetic_user` и могут получать отчёты.

## Доступные сервисы

- **Frontend**: http://localhost:3000
- **Backend API**: http://localhost:8000
- **Airflow UI**: http://localhost:8081 (логин: `admin`, пароль: `admin`)
- **Keycloak**: http://localhost:8080 (админ: `admin`/`admin` для master realm)

## API-методы

Все конечные точки требуют валидный токен доступа Keycloak (Bearer token).

- `GET /reports` — получить отчёты для аутентифицированного пользователя (сопоставление по email в CRM)
- `GET /reports/customer/:customerId` — получить отчёт конкретного клиента (пользователь видит только свои данные)
- `GET /reports/customer/:customerId/telemetry` — получить телеметрию клиента
- `GET /reports/customer/:customerId/stats` — получить агрегированную статистику по клиенту

Аутентификация выполняется через Keycloak. Backend ожидает, что email пользователя присутствует в таблице `crm_customers`.

## ETL-пайплайн

DAG Airflow (`airflow/dags/reports_etl_dag.py`) выполняется ежедневно в 02:00 и осуществляет:

1. Загрузку данных клиентов из `airflow/data/crm_customers.csv`
2. Загрузку телеметрии из `airflow/data/telemetry_data.csv`
3. Объединение и агрегацию в витрину отчётов в базе `reports_db`

## Файлы данных

- `airflow/data/crm_customers.csv` — данные клиентов (customer_id, name, email, phone, registration_date, prosthesis_type, status)
- `airflow/data/telemetry_data.csv` — сырые телеметрические события (customer_id, timestamp, device_id, sensor_type, value, unit, activity_type)

## Конфигурация Keycloak

- Realm: `reports-realm`
- ID клиентов: `reports-frontend` (публичный), `reports-api` (конфиденциальный)
- Требуемая роль: `prothetic_user` для доступа к отчётам
- Роли realm: `user`, `administrator`, `prothetic_user`

Скрипт `setup_keycloak.sh` создаёт тестовых пользователей и назначает им роль `prothetic_user`.

## Устранение неполадок

- **Соединение Airflow не настроено**: Убедитесь, что соединение `reports_postgres` существует; проверьте логи: `docker logs architecture-bionicpro-airflow-scheduler-1`
- **Ошибки Keycloak**: Дождитесь готовности Keycloak перед запуском скрипта; проверьте существование realm.
- **Backend 403**: Проверьте, что у пользователя есть роль `prothetic_user` и его email совпадает с записью в CRM.
- **Frontend не загружает отчёты**: Убедитесь, что backend запущен и CORS настроен для `http://localhost:3000`.

## Разработка

### Пересборка сервисов

```bash
docker-compose build
docker-compose up -d
```

### Разработка DAG Airflow

Редактируйте `airflow/dags/reports_etl_dag.py` и перезапустите планировщик для применения изменений.

### Backend

Находится в `backend/server.js`. Использует `dotenv` для конфигурации (realm, client ID, secret Keycloak).

### Frontend

React-приложение в `frontend/` использует `@react-keycloak/web` для аутентификации.
