# Local environment

Runs Finzi on your machine: MiniStack (local AWS), StackPort, Postgres and the API in Docker, plus the web app from `finzi-web`.

## Prerequisites

- Docker Desktop
- Terraform
- Node.js and npm
- `finzi-api/.env` exists (the `api` service reads it)

## Deploy

Run all commands from this folder (`finzi-infrastructure/environment/local`) unless noted.

1. Start the containers:

   ```sh
   docker-compose up -d
   ```

   The `liquibase` service applies the changesets in `liquibase/changelog/changes` to Postgres, then exits. To change the schema, add a new numbered `.sql` file there. Never edit one that has already run.

2. Create the AWS resources in MiniStack:

   ```sh
   cd terraform
   terraform init   # first run only
   terraform apply
   ```

3. Start the web app:

   ```sh
   cd ../../../../finzi-web
   npm install      # first run only
   npm run dev
   ```

## Services

| Service   | URL                   |
| --------- | --------------------- |
| MiniStack | http://localhost:4566 |
| StackPort | http://localhost:8080 |
| API       | http://localhost:8000 |
| Postgres  | localhost:5432        |

## Stop

```sh
docker-compose down
```
