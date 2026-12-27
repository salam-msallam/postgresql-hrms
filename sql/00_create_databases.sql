SELECT format('CREATE DATABASE %I', 'hrms_db')
WHERE NOT EXISTS (
    SELECT 1
    FROM pg_database
    WHERE datname = 'hrms_db'
) \gexec

SELECT format('CREATE DATABASE %I', 'payroll_db')
WHERE NOT EXISTS (
    SELECT 1
    FROM pg_database
    WHERE datname = 'payroll_db'
) \gexec
