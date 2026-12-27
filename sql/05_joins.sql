SELECT e.employee_number, e.first_name, d.department_code, d.department_name
FROM employees AS e
INNER JOIN departments AS d ON d.department_id = e.department_id
ORDER BY e.employee_number;

SELECT e.employee_number, e.first_name, d.department_code, d.department_name
FROM employees AS e
LEFT JOIN departments AS d ON d.department_id = e.department_id
ORDER BY e.employee_number;

SELECT e.employee_number, e.first_name, d.department_code, d.department_name
FROM employees AS e
RIGHT JOIN departments AS d ON d.department_id = e.department_id
ORDER BY e.employee_number NULLS LAST, d.department_id;

SELECT e.employee_number, e.first_name, d.department_code, d.department_name
FROM employees AS e
FULL JOIN departments AS d ON d.department_id = e.department_id
ORDER BY e.employee_number NULLS LAST, d.department_id;

SELECT e.employee_number, t.leave_code,
       b.allocated_days - b.used_days AS remaining_days,
       CASE WHEN b.leave_balance_id IS NULL THEN 'Missing' ELSE 'Recorded' END AS balance_status
FROM employees AS e
CROSS JOIN leave_types AS t
LEFT JOIN leave_balances AS b
    ON b.employee_id = e.employee_id
   AND b.leave_type_id = t.leave_type_id
   AND b.balance_year = 2026
ORDER BY e.employee_number, t.leave_code;

SELECT e.employee_number, e.first_name AS employee_name,
       m.employee_number AS manager_number, m.first_name AS manager_name
FROM employees AS e
LEFT JOIN employees AS m ON m.employee_id = e.manager_id
ORDER BY e.employee_number;

SELECT e.employee_number, e.first_name, e.last_name,
       b.branch_code, d.department_name, p.position_title
FROM employees AS e
INNER JOIN branches AS b ON b.branch_id = e.branch_id
INNER JOIN positions AS p ON p.position_id = e.position_id
LEFT JOIN departments AS d ON d.department_id = e.department_id
ORDER BY b.branch_code, e.employee_number;

SELECT p.position_code, p.position_title
FROM positions AS p
LEFT JOIN employees AS e
    ON e.position_id = p.position_id
   AND e.employment_status = 'active'
WHERE p.is_active
  AND e.employee_id IS NULL
ORDER BY p.position_code;

SELECT e.employee_number, e.first_name,
       COALESCE(a.status, 'No record') AS attendance_status
FROM employees AS e
LEFT JOIN attendance AS a
    ON a.employee_id = e.employee_id
   AND a.attendance_date = DATE '2026-03-03'
ORDER BY e.employee_number;
