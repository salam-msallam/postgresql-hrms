BEGIN;

INSERT INTO branches (branch_code, branch_name, city)
VALUES
    ('IST', 'Istanbul Headquarters', 'Istanbul'),
    ('ANK', 'Ankara Office', 'Ankara');

INSERT INTO departments (branch_id, department_code, department_name)
SELECT b.branch_id, d.code, d.name
FROM (VALUES
    ('IST', 'EXEC', 'Executive Office'),
    ('IST', 'ENG',  'Engineering'),
    ('IST', 'HR',   'Human Resources'),
    ('ANK', 'HR',   'Human Resources'),
    ('ANK', 'LEGAL','Legal Affairs')
) AS d(branch_code, code, name)
JOIN branches b ON b.branch_code = d.branch_code;

INSERT INTO positions (position_code, position_title)
VALUES
    ('CEO', 'Chief Executive Officer'),
    ('ENG_LEAD', 'Engineering Manager'),
    ('DEV', 'Backend Developer'),
    ('HR', 'HR Specialist'),
    ('TRAINEE', 'Backend Trainee'),
    ('ACC', 'Accountant');

INSERT INTO employees (
    employee_number, first_name, last_name, work_email, hire_date,
    branch_id, department_id, position_id
)
SELECT 'EMP-001', 'Maya', 'Haddad', 'maya@example.com', DATE '2020-03-02',
       b.branch_id, d.department_id, p.position_id
FROM branches b
JOIN departments d ON d.branch_id = b.branch_id
JOIN positions p ON p.position_code = 'CEO'
WHERE b.branch_code = 'IST' AND d.department_code = 'EXEC';

INSERT INTO employees (
    employee_number, first_name, last_name, work_email, hire_date,
    branch_id, department_id, position_id, manager_id
)
SELECT s.emp_no, s.first_name, s.last_name, s.email, s.hired,
       b.branch_id, d.department_id, p.position_id, m.employee_id
FROM (VALUES
    ('EMP-002', 'Omar', 'Saleh', 'omar@example.com', DATE '2021-06-07', 'IST', 'ENG', 'ENG_LEAD'),
    ('EMP-003', 'Rana', 'Naser', 'rana@example.com', DATE '2022-04-04', 'IST', 'HR',  'HR'),
    ('EMP-004', 'Ali',  'Kaya',  'ali@example.com',  DATE '2023-02-01', 'ANK', 'HR',  'HR')
) AS s(emp_no, first_name, last_name, email, hired, branch_code, dept_code, position_code)
JOIN branches b ON b.branch_code = s.branch_code
JOIN departments d ON d.branch_id = b.branch_id AND d.department_code = s.dept_code
JOIN positions p ON p.position_code = s.position_code
JOIN employees m ON m.employee_number = 'EMP-001';

INSERT INTO employees (
    employee_number, first_name, last_name, work_email, hire_date,
    branch_id, department_id, position_id, manager_id
)
SELECT s.emp_no, s.first_name, s.last_name, s.email, s.hired,
       b.branch_id, d.department_id, p.position_id, m.employee_id
FROM (VALUES
    ('EMP-005', 'Lina', 'Aziz', 'lina@example.com', DATE '2024-05-06', 'ENG', 'DEV'),
    ('EMP-006', 'Amir', 'Sami', 'amir@example.com', DATE '2025-03-03', 'ENG', 'DEV'),
    ('EMP-007', 'Sara', 'Noor', 'sara@example.com', DATE '2026-01-05', NULL,  'TRAINEE')
) AS s(emp_no, first_name, last_name, email, hired, dept_code, position_code)
JOIN employees m ON m.employee_number = 'EMP-002'
JOIN branches b ON b.branch_code = 'IST'
JOIN positions p ON p.position_code = s.position_code
LEFT JOIN departments d ON d.branch_id = b.branch_id AND d.department_code = s.dept_code;

INSERT INTO attendance (employee_id, attendance_date, check_in, check_out, status)
SELECT e.employee_id, a.work_day, a.arrival, a.departure, a.status
FROM (VALUES
    ('EMP-005', DATE '2026-02-27', TIMESTAMPTZ '2026-02-27 09:00+03', TIMESTAMPTZ '2026-02-27 17:00+03', 'present'),
    ('EMP-005', DATE '2026-03-02', NULL, NULL, 'leave'),
    ('EMP-005', DATE '2026-03-03', TIMESTAMPTZ '2026-03-03 08:55+03', TIMESTAMPTZ '2026-03-03 17:10+03', 'present'),
    ('EMP-006', DATE '2026-03-02', TIMESTAMPTZ '2026-03-02 09:15+03', TIMESTAMPTZ '2026-03-02 17:30+03', 'remote'),
    ('EMP-006', DATE '2026-03-03', NULL, NULL, 'absent'),
    ('EMP-007', DATE '2026-03-03', TIMESTAMPTZ '2026-03-03 09:00+03', NULL, 'present')
) AS a(emp_no, work_day, arrival, departure, status)
JOIN employees e ON e.employee_number = a.emp_no;

INSERT INTO leave_types (leave_code, leave_name, default_days, is_paid)
VALUES ('ANNUAL', 'Annual Leave', 20, true),
       ('SICK', 'Sick Leave', 10, true);

INSERT INTO leave_balances (employee_id, leave_type_id, balance_year, allocated_days, used_days)
SELECT e.employee_id, t.leave_type_id, 2026, t.default_days,
       CASE WHEN e.employee_number = 'EMP-005' AND t.leave_code = 'ANNUAL'
            THEN 1 ELSE 0 END
FROM employees e
CROSS JOIN leave_types t
WHERE e.employee_number IN ('EMP-001', 'EMP-002', 'EMP-003', 'EMP-004', 'EMP-005', 'EMP-006', 'EMP-007')
  AND t.leave_code IN ('ANNUAL', 'SICK');

INSERT INTO leave_requests (
    employee_id, leave_type_id, start_date, end_date, requested_days,
    status, reason, reviewed_by, reviewed_at
)
SELECT e.employee_id, t.leave_type_id, r.starts, r.ends, r.days,
       r.status, r.reason, e.manager_id, r.reviewed_at
FROM (VALUES
    ('EMP-005', 'ANNUAL', DATE '2026-03-02', DATE '2026-03-02', 1, 'approved', 'Family event', TIMESTAMPTZ '2026-02-25 10:00+03'),
    ('EMP-006', 'ANNUAL', DATE '2026-03-05', DATE '2026-03-06', 2, 'rejected', 'Travel', TIMESTAMPTZ '2026-02-26 14:00+03')
) AS r(emp_no, leave_code, starts, ends, days, status, reason, reviewed_at)
JOIN employees e ON e.employee_number = r.emp_no
JOIN leave_types t ON t.leave_code = r.leave_code;

INSERT INTO leave_requests (employee_id, leave_type_id, start_date, end_date, requested_days, reason)
SELECT e.employee_id, t.leave_type_id, DATE '2026-12-29', DATE '2026-12-30', 2, 'Family visit'
FROM employees e
CROSS JOIN leave_types t
WHERE e.employee_number = 'EMP-007' AND t.leave_code = 'ANNUAL';

COMMIT;

SELECT (SELECT count(*) FROM branches) AS branches,
       (SELECT count(*) FROM departments) AS departments,
       (SELECT count(*) FROM positions) AS positions,
       (SELECT count(*) FROM employees) AS employees,
       (SELECT count(*) FROM attendance) AS attendance,
       (SELECT count(*) FROM leave_types) AS leave_types,
       (SELECT count(*) FROM leave_balances) AS leave_balances,
       (SELECT count(*) FROM leave_requests) AS leave_requests;

UPDATE employees
SET phone = '+1-202-555-0147',
    updated_at = CURRENT_TIMESTAMP
WHERE employee_number = 'EMP-005'
  AND phone IS NULL
RETURNING employee_number, first_name, OLD.phone AS old_phone, NEW.phone AS new_phone;

UPDATE departments AS d
SET department_name = 'People Operations',
    updated_at = CURRENT_TIMESTAMP
FROM branches AS b
WHERE d.branch_id = b.branch_id
  AND b.branch_code = 'IST'
  AND d.department_code = 'HR'
  AND d.department_name = 'Human Resources'
RETURNING b.branch_code, d.department_code,
          OLD.department_name AS old_name, NEW.department_name AS new_name;

UPDATE leave_requests
SET status = 'cancelled',
    cancelled_at = CURRENT_TIMESTAMP,
    updated_at = CURRENT_TIMESTAMP
WHERE leave_request_id = (
    SELECT r.leave_request_id
    FROM leave_requests AS r
    JOIN employees AS e ON e.employee_id = r.employee_id
    JOIN leave_types AS t ON t.leave_type_id = r.leave_type_id
    WHERE e.employee_number = 'EMP-007'
      AND t.leave_code = 'ANNUAL'
      AND r.start_date = DATE '2026-12-29'
      AND r.end_date = DATE '2026-12-30'
      AND r.status = 'pending'
)
  AND status = 'pending'
RETURNING leave_request_id, OLD.status AS old_status, NEW.status AS new_status, cancelled_at;

BEGIN;

CREATE TEMP TABLE practice_attendance (
    employee_number varchar(30) NOT NULL,
    attendance_date date NOT NULL,
    PRIMARY KEY (employee_number, attendance_date)
);

INSERT INTO pg_temp.practice_attendance (employee_number, attendance_date)
VALUES ('DEMO-001', DATE '2026-03-02'),
       ('DEMO-001', DATE '2026-03-03');

SELECT employee_number, attendance_date
FROM pg_temp.practice_attendance
WHERE employee_number = 'DEMO-001'
  AND attendance_date = DATE '2026-03-02';

DELETE FROM pg_temp.practice_attendance
WHERE employee_number = 'DEMO-001'
  AND attendance_date = DATE '2026-03-02'
RETURNING employee_number, attendance_date;

SELECT employee_number, attendance_date
FROM pg_temp.practice_attendance
ORDER BY attendance_date;

ROLLBACK;
