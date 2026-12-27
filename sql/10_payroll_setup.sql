BEGIN;

DO $$
BEGIN
    IF current_database() <> 'payroll_db' THEN
        RAISE EXCEPTION 'Connect to payroll_db first. Current database: %', current_database();
    END IF;
END;
$$;

CREATE TABLE IF NOT EXISTS public.employee_salaries (
    salary_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_number varchar(30) NOT NULL,
    effective_from date NOT NULL,
    base_salary numeric(12,2) NOT NULL,
    created_at timestamptz NOT NULL DEFAULT current_timestamp,
    CONSTRAINT employee_salaries_number_check
        CHECK (btrim(employee_number) <> '' AND employee_number = btrim(employee_number)),
    CONSTRAINT employee_salaries_month_check CHECK (EXTRACT(DAY FROM effective_from) = 1),
    CONSTRAINT employee_salaries_amount_check
        CHECK (base_salary > 0 AND base_salary <> 'NaN'::numeric),
    CONSTRAINT employee_salaries_rate_key UNIQUE (employee_number, effective_from)
);

CREATE TABLE IF NOT EXISTS public.salary_payments (
    payment_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_number varchar(30) NOT NULL,
    salary_effective_from date NOT NULL,
    payroll_month date NOT NULL,
    paid_on date NOT NULL,
    base_pay numeric(12,2) NOT NULL,
    bonus numeric(12,2) NOT NULL DEFAULT 0,
    deductions numeric(12,2) NOT NULL DEFAULT 0,
    net_pay numeric(13,2) GENERATED ALWAYS AS (base_pay + bonus - deductions) STORED,
    created_at timestamptz NOT NULL DEFAULT current_timestamp,
    CONSTRAINT salary_payments_rate_fkey
        FOREIGN KEY (employee_number, salary_effective_from)
        REFERENCES public.employee_salaries (employee_number, effective_from)
        ON DELETE RESTRICT,
    CONSTRAINT salary_payments_employee_month_key UNIQUE (employee_number, payroll_month),
    CONSTRAINT salary_payments_month_check CHECK (EXTRACT(DAY FROM payroll_month) = 1),
    CONSTRAINT salary_payments_dates_check
        CHECK (salary_effective_from <= payroll_month AND payroll_month <= paid_on),
    CONSTRAINT salary_payments_amounts_check CHECK (
        base_pay > 0 AND base_pay <> 'NaN'::numeric
        AND bonus >= 0 AND bonus <> 'NaN'::numeric
        AND deductions BETWEEN 0 AND base_pay + bonus
    )
);

INSERT INTO public.employee_salaries (employee_number, effective_from, base_salary)
VALUES
    ('EMP-001', DATE '2026-01-01', 120000.00),
    ('EMP-002', DATE '2026-01-01',  95000.00),
    ('EMP-003', DATE '2026-01-01',  68000.00),
    ('EMP-004', DATE '2026-01-01',  65000.00),
    ('EMP-005', DATE '2026-01-01',  70000.00),
    ('EMP-005', DATE '2026-03-01',  75000.00),
    ('EMP-006', DATE '2026-01-01',  70000.00),
    ('EMP-007', DATE '2026-02-01',  25000.00)
ON CONFLICT (employee_number, effective_from) DO NOTHING;

WITH sample_payments (employee_number, payroll_month, paid_on, bonus, deductions) AS (
    VALUES
        ('EMP-001', DATE '2026-02-01', DATE '2026-02-27', 5000, 1000),
        ('EMP-002', DATE '2026-02-01', DATE '2026-02-27', 3000,  800),
        ('EMP-003', DATE '2026-02-01', DATE '2026-02-27',    0,  500),
        ('EMP-004', DATE '2026-02-01', DATE '2026-02-27',    0,  500),
        ('EMP-005', DATE '2026-02-01', DATE '2026-02-27', 1000,  500),
        ('EMP-006', DATE '2026-02-01', DATE '2026-02-27',    0,  500),
        ('EMP-007', DATE '2026-02-01', DATE '2026-02-27',    0,    0),
        ('EMP-001', DATE '2026-03-01', DATE '2026-03-31', 5000, 1000),
        ('EMP-002', DATE '2026-03-01', DATE '2026-03-31', 3000,  800),
        ('EMP-003', DATE '2026-03-01', DATE '2026-03-31',    0,  500),
        ('EMP-004', DATE '2026-03-01', DATE '2026-03-31', 1000,  500),
        ('EMP-005', DATE '2026-03-01', DATE '2026-03-31', 2000,  500),
        ('EMP-006', DATE '2026-03-01', DATE '2026-04-01',    0,  500)
)
INSERT INTO public.salary_payments (
    employee_number, salary_effective_from, payroll_month, paid_on, base_pay, bonus, deductions
)
SELECT p.employee_number, s.effective_from, p.payroll_month, p.paid_on,
       s.base_salary, p.bonus, p.deductions
FROM sample_payments AS p
LEFT JOIN LATERAL (
    SELECT effective_from, base_salary
    FROM public.employee_salaries
    WHERE employee_number = p.employee_number AND effective_from <= p.payroll_month
    ORDER BY effective_from DESC
    LIMIT 1
) AS s ON true
ON CONFLICT (employee_number, payroll_month) DO NOTHING;

COMMIT;

SELECT current_database() AS database_name,
       COUNT(DISTINCT employee_number) AS employees,
       COUNT(*) AS salary_versions,
       (SELECT COUNT(*) FROM public.salary_payments) AS payments
FROM public.employee_salaries;

SELECT employee_number, payroll_month, salary_effective_from, paid_on,
       base_pay, bonus, deductions, net_pay
FROM public.salary_payments
WHERE employee_number = 'EMP-005'
ORDER BY payroll_month;

SELECT payroll_month, COUNT(*) AS payment_count, SUM(net_pay) AS total_net_pay
FROM public.salary_payments
GROUP BY payroll_month
ORDER BY payroll_month;

SELECT DISTINCT s.employee_number
FROM public.employee_salaries AS s
WHERE s.effective_from <= DATE '2026-03-01'
  AND NOT EXISTS (
      SELECT 1 FROM public.salary_payments AS p
      WHERE p.employee_number = s.employee_number
        AND p.payroll_month = DATE '2026-03-01'
  )
ORDER BY s.employee_number;
