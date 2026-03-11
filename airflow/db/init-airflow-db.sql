DO
$do$
BEGIN
   IF NOT EXISTS (
      SELECT FROM pg_catalog.pg_roles
      WHERE  rolname = 'airflow') THEN

      CREATE ROLE airflow LOGIN PASSWORD 'airflow';
   END IF;
END
$do$;

GRANT ALL PRIVILEGES ON DATABASE airflow TO airflow;
