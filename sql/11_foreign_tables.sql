BEGIN;

DO $$
BEGIN
    IF current_database() <> 'hrms_db' THEN
        RAISE EXCEPTION 'Open Query Tool on hrms_db for section A';
    END IF;
END;
$$;

CREATE EXTENSION IF NOT EXISTS postgres_fdw;
CREATE SCHEMA IF NOT EXISTS payroll;

CREATE SERVER IF NOT EXISTS payroll_server
    FOREIGN DATA WRAPPER postgres_fdw
    OPTIONS (host '127.0.0.1', port '5432', dbname 'payroll_db', updatable 'false');

DO $$
DECLARE
    reader_password text;
BEGIN
    IF EXISTS (
        SELECT 1 FROM pg_user_mappings
        WHERE srvname = 'payroll_server' AND umuser = current_user::regrole
    ) THEN
        RETURN;
    END IF;

    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'hrms_payroll_reader') THEN
        RAISE EXCEPTION 'hrms_payroll_reader already exists. Check the original HRMS login and mapping before continuing.';
    END IF;

    reader_password := gen_random_uuid()::text;
    EXECUTE format('CREATE ROLE hrms_payroll_reader LOGIN PASSWORD %L', reader_password);
    EXECUTE format(
        'CREATE USER MAPPING FOR CURRENT_USER SERVER payroll_server OPTIONS (user %L, password %L)',
        'hrms_payroll_reader', reader_password
    );
END;
$$;

CREATE FOREIGN TABLE IF NOT EXISTS payroll.employee_salaries (
    salary_id bigint,
    employee_number varchar(30),
    effective_from date,
    base_salary numeric(12,2)
)
SERVER payroll_server
OPTIONS (schema_name 'public', table_name 'employee_salaries');

CREATE FOREIGN TABLE IF NOT EXISTS payroll.salary_payments (
    payment_id bigint,
    employee_number varchar(30),
    salary_effective_from date,
    payroll_month date,
    paid_on date,
    base_pay numeric(12,2),
    bonus numeric(12,2),
    deductions numeric(12,2),
    net_pay numeric(13,2)
)
SERVER payroll_server
OPTIONS (schema_name 'public', table_name 'salary_payments');

COMMIT;

BEGIN;

DO $$
BEGIN
    IF current_database() <> 'payroll_db' THEN
        RAISE EXCEPTION 'Open Query Tool on payroll_db for section B';
    END IF;
END;
$$;

GRANT CONNECT ON DATABASE payroll_db TO hrms_payroll_reader;
GRANT USAGE ON SCHEMA public TO hrms_payroll_reader;
GRANT SELECT ON public.employee_salaries, public.salary_payments TO hrms_payroll_reader;

COMMIT;

SELECT current_database() AS local_database,
       (SELECT COUNT(*) FROM payroll.employee_salaries) AS salary_versions,
       (SELECT COUNT(*) FROM payroll.salary_payments) AS payments;

WITH march_rates AS (
    SELECT DISTINCT ON (employee_number) employee_number, effective_from, base_salary
    FROM payroll.employee_salaries
    WHERE effective_from <= DATE '2026-03-01'
    ORDER BY employee_number, effective_from DESC
)
SELECT e.employee_number, e.first_name, e.last_name, d.department_name,
       r.effective_from, r.base_salary, p.paid_on, p.net_pay,
       CASE WHEN r.employee_number IS NULL THEN 'No salary rate'
            WHEN p.payment_id IS NULL THEN 'No payment recorded'
            ELSE 'Paid' END AS payment_status
FROM public.employees AS e
LEFT JOIN public.departments AS d ON d.department_id = e.department_id
LEFT JOIN march_rates AS r ON r.employee_number = e.employee_number
LEFT JOIN payroll.salary_payments AS p
    ON p.employee_number = e.employee_number AND p.payroll_month = DATE '2026-03-01'
ORDER BY e.employee_number;

SELECT p.payroll_month, b.branch_code, d.department_code,
       COALESCE(d.department_name, 'Unassigned') AS department_name,
       COUNT(*) AS payments, SUM(p.net_pay) AS total_net_pay
FROM payroll.salary_payments AS p
JOIN public.employees AS e ON e.employee_number = p.employee_number
JOIN public.branches AS b ON b.branch_id = e.branch_id
LEFT JOIN public.departments AS d ON d.department_id = e.department_id
GROUP BY p.payroll_month, b.branch_code, d.department_id, d.department_code, d.department_name
ORDER BY p.payroll_month, b.branch_code, d.department_code NULLS LAST;

SELECT COALESCE(e.employee_number, s.employee_number) AS employee_number,
       CASE WHEN e.employee_number IS NULL THEN 'Only in payroll_db'
            ELSE 'Only in hrms_db' END AS found_in
FROM public.employees AS e
FULL JOIN (SELECT DISTINCT employee_number FROM payroll.employee_salaries) AS s
    ON s.employee_number = e.employee_number
WHERE e.employee_number IS NULL OR s.employee_number IS NULL
ORDER BY 1;

SELECT employee_number, payroll_month, bonus, net_pay
FROM payroll.salary_payments
WHERE employee_number = 'EMP-005' AND payroll_month = DATE '2026-03-01';
