CREATE OR REPLACE VIEW v_employee_hierarchy AS
WITH RECURSIVE org_tree AS (
    SELECT employee_id, employee_number, manager_id, 1 AS hierarchy_level,
           ARRAY[employee_number::text] AS number_path
    FROM employees
    WHERE manager_id IS NULL

    UNION ALL

    SELECT child.employee_id, child.employee_number, child.manager_id,
           parent.hierarchy_level + 1,
           array_append(parent.number_path, child.employee_number::text)
    FROM org_tree AS parent
    JOIN employees AS child ON child.manager_id = parent.employee_id
)
SELECT tree.employee_id, tree.employee_number,
       e.first_name || ' ' || e.last_name AS employee_name,
       m.employee_number AS manager_number,
       tree.hierarchy_level, tree.number_path,
       array_to_string(tree.number_path, ' -> ') AS reporting_path
FROM org_tree AS tree
JOIN employees AS e ON e.employee_id = tree.employee_id
LEFT JOIN employees AS m ON m.employee_id = tree.manager_id;

SELECT hierarchy_level,
       repeat('    ', hierarchy_level - 1) || employee_name AS organization_chart,
       employee_number, manager_number
FROM v_employee_hierarchy
ORDER BY number_path;

WITH RECURSIVE team AS (
    SELECT employee_id, employee_number, first_name, last_name, 0 AS distance
    FROM employees
    WHERE employee_number = 'EMP-002'

    UNION ALL

    SELECT e.employee_id, e.employee_number, e.first_name, e.last_name,
           t.distance + 1
    FROM team AS t
    JOIN employees AS e ON e.manager_id = t.employee_id
)
CYCLE employee_id SET is_cycle USING visited_ids
SELECT employee_number, first_name, last_name, distance,
       CASE WHEN distance = 1 THEN 'Direct' ELSE 'Indirect' END AS report_type
FROM team
WHERE distance > 0 AND NOT is_cycle
ORDER BY distance, employee_number;

SELECT employee_number, employee_name, hierarchy_level, reporting_path
FROM v_employee_hierarchy
WHERE employee_number = 'EMP-007';

WITH RECURSIVE manager_chain AS (
    SELECT e.employee_number AS starting_employee, e.employee_id, e.manager_id,
           e.employee_number::text AS chain
    FROM employees AS e
    WHERE NOT EXISTS (
        SELECT 1 FROM v_employee_hierarchy AS h WHERE h.employee_id = e.employee_id
    )

    UNION ALL

    SELECT c.starting_employee, m.employee_id, m.manager_id,
           c.chain || ' -> ' || m.employee_number
    FROM manager_chain AS c
    JOIN employees AS m ON m.employee_id = c.manager_id
)
CYCLE employee_id SET is_cycle USING visited_ids
SELECT starting_employee, chain AS path_to_cycle
FROM manager_chain
WHERE is_cycle
ORDER BY starting_employee;
