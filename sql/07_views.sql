BEGIN;

CREATE OR REPLACE VIEW v_employee_directory AS
SELECT e.employee_id, e.employee_number,
       e.first_name || ' ' || e.last_name AS employee_name,
       e.work_email, e.phone, e.hire_date, e.employment_status,
       b.branch_id, b.branch_code, b.branch_name,
       d.department_id, d.department_code, d.department_name,
       p.position_code, p.position_title, e.manager_id
FROM employees AS e
JOIN branches AS b ON b.branch_id = e.branch_id
JOIN positions AS p ON p.position_id = e.position_id
LEFT JOIN departments AS d ON d.department_id = e.department_id;

CREATE OR REPLACE VIEW v_employee_managers AS
SELECT e.employee_number, e.employee_name, e.branch_code, e.department_name,
       m.employee_number AS manager_number,
       m.first_name || ' ' || m.last_name AS manager_name
FROM v_employee_directory AS e
LEFT JOIN employees AS m ON m.employee_id = e.manager_id;

CREATE OR REPLACE VIEW v_leave_requests AS
SELECT r.leave_request_id, e.employee_number, e.employee_name,
       t.leave_code, t.leave_name, r.start_date, r.end_date, r.requested_days,
       r.status, reviewer.employee_number AS reviewer_number,
       reviewer.first_name || ' ' || reviewer.last_name AS reviewer_name,
       r.reviewed_at, r.cancelled_at
FROM leave_requests AS r
JOIN v_employee_directory AS e ON e.employee_id = r.employee_id
JOIN leave_types AS t ON t.leave_type_id = r.leave_type_id
LEFT JOIN employees AS reviewer ON reviewer.employee_id = r.reviewed_by;

CREATE OR REPLACE VIEW v_leave_balances AS
SELECT e.employee_number, e.employee_name, t.leave_code, t.leave_name,
       b.balance_year, b.allocated_days, b.used_days,
       b.allocated_days - b.used_days AS remaining_days
FROM leave_balances AS b
JOIN v_employee_directory AS e ON e.employee_id = b.employee_id
JOIN leave_types AS t ON t.leave_type_id = b.leave_type_id;

CREATE OR REPLACE VIEW v_attendance AS
SELECT e.employee_id, e.employee_number, e.employee_name,
       a.attendance_date, a.status, a.check_in, a.check_out,
       a.check_in IS NOT NULL AND a.check_out IS NULL AS is_open,
       EXTRACT(EPOCH FROM (a.check_out - a.check_in)) / 3600 AS worked_hours
FROM attendance AS a
JOIN v_employee_directory AS e ON e.employee_id = a.employee_id;

CREATE OR REPLACE VIEW v_monthly_attendance AS
SELECT employee_id, employee_number,
       date_trunc('month', attendance_date::timestamp)::date AS month_start,
       COUNT(*) AS recorded_days,
       COUNT(*) FILTER (WHERE status = 'present') AS present_days,
       COUNT(*) FILTER (WHERE status = 'remote') AS remote_days,
       COUNT(*) FILTER (WHERE status = 'absent') AS absent_days,
       COUNT(*) FILTER (WHERE status = 'leave') AS leave_days,
       COUNT(*) FILTER (WHERE is_open) AS open_shifts,
       ROUND(COALESCE(SUM(worked_hours), 0), 2) AS completed_hours
FROM v_attendance
GROUP BY employee_id, employee_number, date_trunc('month', attendance_date::timestamp)::date;

COMMIT;

SELECT * FROM v_employee_directory ORDER BY employee_number;
SELECT * FROM v_employee_managers ORDER BY employee_number;
SELECT * FROM v_leave_requests ORDER BY start_date, leave_request_id;
SELECT * FROM v_leave_balances WHERE balance_year = 2026 ORDER BY employee_number, leave_code;
SELECT * FROM v_attendance ORDER BY attendance_date, employee_number;
SELECT * FROM v_monthly_attendance ORDER BY month_start, employee_number;
