
#!/bin/bash
set -e

DB_NAME="postgresml"
DB_USER="postgresml"

echo "Initializing fraud detection database..."

for file in /app/init/*.sql; do
    echo "Executing: $file"

    sudo -u "$DB_USER" psql \
        -d "$DB_NAME" \
        -v ON_ERROR_STOP=1 \
        -P pager=off \
        -f "$file"
done

echo "Database initialization completed."
