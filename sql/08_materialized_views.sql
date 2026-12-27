BEGIN;

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_monthly_attendance AS
SELECT * FROM v_monthly_attendance;

CREATE UNIQUE INDEX IF NOT EXISTS mv_monthly_attendance_key
    ON mv_monthly_attendance (employee_id, month_start);

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_department_statistics AS
SELECT d.department_id, b.branch_code, d.department_code, d.department_name,
       COUNT(e.employee_id) AS assigned_employees,
       COUNT(*) FILTER (WHERE e.employment_status = 'active') AS active_employees,
       COUNT(*) FILTER (WHERE e.employment_status = 'on_leave') AS employees_on_leave
FROM departments AS d
JOIN branches AS b ON b.branch_id = d.branch_id
LEFT JOIN employees AS e ON e.department_id = d.department_id
GROUP BY d.department_id, b.branch_code, d.department_code, d.department_name;

CREATE UNIQUE INDEX IF NOT EXISTS mv_department_statistics_key
    ON mv_department_statistics (department_id);

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_monthly_leave_statistics AS
SELECT date_trunc('month', start_date::timestamp)::date AS month_start,
       leave_code, COUNT(*) AS total_requests,
       COUNT(*) FILTER (WHERE status = 'pending') AS pending_requests,
       COUNT(*) FILTER (WHERE status = 'approved') AS approved_requests,
       COUNT(*) FILTER (WHERE status = 'rejected') AS rejected_requests,
       COUNT(*) FILTER (WHERE status = 'cancelled') AS cancelled_requests,
       COALESCE(SUM(requested_days) FILTER (WHERE status = 'approved'), 0) AS approved_days
FROM v_leave_requests
GROUP BY date_trunc('month', start_date::timestamp)::date, leave_code;

CREATE UNIQUE INDEX IF NOT EXISTS mv_monthly_leave_statistics_key
    ON mv_monthly_leave_statistics (month_start, leave_code);

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_employee_attendance_summary AS
SELECT e.employee_id, e.employee_number, e.employee_name,
       COUNT(a.attendance_date) AS recorded_days,
       COUNT(a.check_in) AS days_checked_in,
       COUNT(*) FILTER (WHERE a.status = 'absent') AS absent_days,
       COUNT(*) FILTER (WHERE a.is_open) AS open_shifts,
       ROUND(COALESCE(SUM(a.worked_hours), 0), 2) AS completed_hours
FROM v_employee_directory AS e
LEFT JOIN v_attendance AS a ON a.employee_id = e.employee_id
GROUP BY e.employee_id, e.employee_number, e.employee_name;

CREATE UNIQUE INDEX IF NOT EXISTS mv_employee_attendance_summary_key
    ON mv_employee_attendance_summary (employee_id);

COMMIT;

SELECT * FROM mv_monthly_attendance ORDER BY month_start, employee_number;
SELECT * FROM mv_department_statistics ORDER BY branch_code, department_code;
SELECT * FROM mv_monthly_leave_statistics ORDER BY month_start, leave_code;
SELECT * FROM mv_employee_attendance_summary ORDER BY employee_number;
