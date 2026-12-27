SELECT employee_number, first_name, last_name, hire_date
FROM employees
ORDER BY employee_number;

SELECT employee_number, first_name, last_name, hire_date
FROM employees
WHERE employment_status = 'active'
  AND hire_date >= DATE '2024-01-01'
ORDER BY hire_date DESC, employee_number;

SELECT employee_number, first_name, last_name,
       COALESCE(phone, 'No phone on file') AS contact_phone
FROM employees
WHERE department_id IS NULL
ORDER BY employee_number;

SELECT DISTINCT status
FROM attendance
WHERE attendance_date >= DATE '2026-03-01'
  AND attendance_date < DATE '2026-04-01'
ORDER BY status;

SELECT employee_number, first_name, last_name, hire_date
FROM employees
ORDER BY hire_date DESC, employee_number
LIMIT 3 OFFSET 3;

SELECT employee_id, attendance_date, status,
       CASE
           WHEN check_in IS NULL THEN 'No shift'
           WHEN check_out IS NULL THEN 'Open shift'
           ELSE 'Completed shift'
       END AS shift_state
FROM attendance
ORDER BY attendance_date, employee_id;

SELECT COUNT(*) AS request_count,
       SUM(requested_days) AS total_requested_days,
       ROUND(AVG(requested_days), 2) AS average_requested_days,
       MIN(requested_days) AS shortest_request,
       MAX(requested_days) AS longest_request
FROM leave_requests;

SELECT attendance_date, COUNT(*) AS records, COUNT(check_out) AS completed_shifts
FROM attendance
GROUP BY attendance_date
ORDER BY attendance_date;

SELECT attendance_date, COUNT(check_in) AS arrivals
FROM attendance
WHERE attendance_date >= DATE '2026-03-01'
  AND attendance_date < DATE '2026-04-01'
GROUP BY attendance_date
HAVING COUNT(check_in) >= 2
ORDER BY attendance_date;

SELECT employee_number, first_name, last_name
FROM employees
WHERE employee_id IN (
    SELECT employee_id
    FROM leave_requests
    WHERE status = 'approved'
)
ORDER BY employee_number;

SELECT leave_request_id, requested_days, status
FROM leave_requests
WHERE requested_days > (SELECT AVG(requested_days) FROM leave_requests)
ORDER BY requested_days DESC, leave_request_id;
