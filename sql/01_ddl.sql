CREATE TABLE branches (
    branch_id bigint GENERATED ALWAYS AS IDENTITY,
    branch_code varchar(20) NOT NULL,
    branch_name varchar(100) NOT NULL,
    city varchar(100) NOT NULL,
    address text,
    phone varchar(30),
    is_active boolean NOT NULL DEFAULT true,
    created_at timestamptz NOT NULL DEFAULT current_timestamp,
    updated_at timestamptz NOT NULL DEFAULT current_timestamp,
    CONSTRAINT branches_pkey PRIMARY KEY (branch_id),
    CONSTRAINT branches_branch_code_key UNIQUE (branch_code),
    CONSTRAINT branches_phone_key UNIQUE (phone),
    CONSTRAINT branches_branch_code_not_blank CHECK (btrim(branch_code) <> ''),
    CONSTRAINT branches_branch_name_not_blank CHECK (btrim(branch_name) <> ''),
    CONSTRAINT branches_city_not_blank CHECK (btrim(city) <> '')
);

CREATE TABLE departments (
    department_id bigint GENERATED ALWAYS AS IDENTITY,
    branch_id bigint NOT NULL,
    department_code varchar(20) NOT NULL,
    department_name varchar(100) NOT NULL,
    description text,
    is_active boolean NOT NULL DEFAULT true,
    created_at timestamptz NOT NULL DEFAULT current_timestamp,
    updated_at timestamptz NOT NULL DEFAULT current_timestamp,
    CONSTRAINT departments_pkey PRIMARY KEY (department_id),
    CONSTRAINT departments_branch_department_key UNIQUE (branch_id, department_code),
    CONSTRAINT departments_id_branch_key UNIQUE (department_id, branch_id),
    CONSTRAINT departments_branch_id_fkey
        FOREIGN KEY (branch_id) REFERENCES branches (branch_id)
        ON DELETE RESTRICT,
    CONSTRAINT departments_department_code_not_blank CHECK (btrim(department_code) <> ''),
    CONSTRAINT departments_department_name_not_blank CHECK (btrim(department_name) <> '')
);

CREATE TABLE positions (
    position_id bigint GENERATED ALWAYS AS IDENTITY,
    position_code varchar(20) NOT NULL,
    position_title varchar(100) NOT NULL,
    description text,
    is_active boolean NOT NULL DEFAULT true,
    created_at timestamptz NOT NULL DEFAULT current_timestamp,
    updated_at timestamptz NOT NULL DEFAULT current_timestamp,
    CONSTRAINT positions_pkey PRIMARY KEY (position_id),
    CONSTRAINT positions_position_code_key UNIQUE (position_code),
    CONSTRAINT positions_position_title_key UNIQUE (position_title),
    CONSTRAINT positions_position_code_not_blank CHECK (btrim(position_code) <> ''),
    CONSTRAINT positions_position_title_not_blank CHECK (btrim(position_title) <> '')
);

CREATE TABLE employees (
    employee_id bigint GENERATED ALWAYS AS IDENTITY,
    employee_number varchar(30) NOT NULL,
    first_name varchar(80) NOT NULL,
    last_name varchar(80) NOT NULL,
    work_email varchar(255) NOT NULL,
    phone varchar(30),
    birth_date date,
    hire_date date NOT NULL,
    employment_status varchar(20) NOT NULL DEFAULT 'active',
    branch_id bigint NOT NULL,
    department_id bigint,
    position_id bigint NOT NULL,
    manager_id bigint,
    created_at timestamptz NOT NULL DEFAULT current_timestamp,
    updated_at timestamptz NOT NULL DEFAULT current_timestamp,
    CONSTRAINT employees_pkey PRIMARY KEY (employee_id),
    CONSTRAINT employees_employee_number_key UNIQUE (employee_number),
    CONSTRAINT employees_work_email_key UNIQUE (work_email),
    CONSTRAINT employees_phone_key UNIQUE (phone),
    CONSTRAINT employees_branch_id_fkey
        FOREIGN KEY (branch_id) REFERENCES branches (branch_id)
        ON DELETE RESTRICT,
    CONSTRAINT employees_department_branch_fkey
        FOREIGN KEY (department_id, branch_id)
        REFERENCES departments (department_id, branch_id)
        ON DELETE RESTRICT,
    CONSTRAINT employees_position_id_fkey
        FOREIGN KEY (position_id) REFERENCES positions (position_id)
        ON DELETE RESTRICT,
    CONSTRAINT employees_manager_id_fkey
        FOREIGN KEY (manager_id) REFERENCES employees (employee_id)
        ON DELETE SET NULL,
    CONSTRAINT employees_employee_number_not_blank CHECK (btrim(employee_number) <> ''),
    CONSTRAINT employees_first_name_not_blank CHECK (btrim(first_name) <> ''),
    CONSTRAINT employees_last_name_not_blank CHECK (btrim(last_name) <> ''),
    CONSTRAINT employees_work_email_not_blank CHECK (btrim(work_email) <> ''),
    CONSTRAINT employees_birth_before_hire CHECK (birth_date IS NULL OR birth_date < hire_date),
    CONSTRAINT employees_employment_status_check
        CHECK (employment_status IN ('active', 'on_leave', 'suspended', 'terminated')),
    CONSTRAINT employees_manager_not_self CHECK (manager_id IS NULL OR manager_id <> employee_id)
);

CREATE TABLE attendance (
    attendance_id bigint GENERATED ALWAYS AS IDENTITY,
    employee_id bigint NOT NULL,
    attendance_date date NOT NULL,
    check_in timestamptz,
    check_out timestamptz,
    status varchar(20) NOT NULL DEFAULT 'present',
    notes text,
    created_at timestamptz NOT NULL DEFAULT current_timestamp,
    updated_at timestamptz NOT NULL DEFAULT current_timestamp,
    CONSTRAINT attendance_pkey PRIMARY KEY (attendance_id),
    CONSTRAINT attendance_employee_date_key UNIQUE (employee_id, attendance_date),
    CONSTRAINT attendance_employee_id_fkey
        FOREIGN KEY (employee_id) REFERENCES employees (employee_id)
        ON DELETE RESTRICT,
    CONSTRAINT attendance_status_check
        CHECK (status IN ('present', 'absent', 'remote', 'leave')),
    CONSTRAINT attendance_time_order_check
        CHECK (check_out IS NULL OR (check_in IS NOT NULL AND check_out > check_in)),
    CONSTRAINT attendance_status_time_check
        CHECK (
            (status IN ('present', 'remote') AND check_in IS NOT NULL)
            OR (status IN ('absent', 'leave') AND check_in IS NULL AND check_out IS NULL)
        )
);

CREATE TABLE leave_types (
    leave_type_id bigint GENERATED ALWAYS AS IDENTITY,
    leave_code varchar(20) NOT NULL,
    leave_name varchar(100) NOT NULL,
    default_days numeric(5,2) NOT NULL DEFAULT 0,
    is_paid boolean NOT NULL DEFAULT true,
    is_active boolean NOT NULL DEFAULT true,
    created_at timestamptz NOT NULL DEFAULT current_timestamp,
    updated_at timestamptz NOT NULL DEFAULT current_timestamp,
    CONSTRAINT leave_types_pkey PRIMARY KEY (leave_type_id),
    CONSTRAINT leave_types_leave_code_key UNIQUE (leave_code),
    CONSTRAINT leave_types_leave_name_key UNIQUE (leave_name),
    CONSTRAINT leave_types_leave_code_not_blank CHECK (btrim(leave_code) <> ''),
    CONSTRAINT leave_types_leave_name_not_blank CHECK (btrim(leave_name) <> ''),
    CONSTRAINT leave_types_default_days_check CHECK (default_days >= 0)
);

CREATE TABLE leave_balances (
    leave_balance_id bigint GENERATED ALWAYS AS IDENTITY,
    employee_id bigint NOT NULL,
    leave_type_id bigint NOT NULL,
    balance_year smallint NOT NULL,
    allocated_days numeric(5,2) NOT NULL DEFAULT 0,
    used_days numeric(5,2) NOT NULL DEFAULT 0,
    created_at timestamptz NOT NULL DEFAULT current_timestamp,
    updated_at timestamptz NOT NULL DEFAULT current_timestamp,
    CONSTRAINT leave_balances_pkey PRIMARY KEY (leave_balance_id),
    CONSTRAINT leave_balances_employee_type_year_key
        UNIQUE (employee_id, leave_type_id, balance_year),
    CONSTRAINT leave_balances_employee_id_fkey
        FOREIGN KEY (employee_id) REFERENCES employees (employee_id)
        ON DELETE RESTRICT,
    CONSTRAINT leave_balances_leave_type_id_fkey
        FOREIGN KEY (leave_type_id) REFERENCES leave_types (leave_type_id)
        ON DELETE RESTRICT,
    CONSTRAINT leave_balances_year_check CHECK (balance_year BETWEEN 2000 AND 2200),
    CONSTRAINT leave_balances_allocated_days_check CHECK (allocated_days >= 0),
    CONSTRAINT leave_balances_used_days_check
        CHECK (used_days >= 0 AND used_days <= allocated_days)
);

CREATE TABLE leave_requests (
    leave_request_id bigint GENERATED ALWAYS AS IDENTITY,
    employee_id bigint NOT NULL,
    leave_type_id bigint NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    requested_days numeric(5,2) NOT NULL,
    status varchar(20) NOT NULL DEFAULT 'pending',
    reason text,
    reviewed_by bigint,
    reviewed_at timestamptz,
    decision_note text,
    cancelled_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT current_timestamp,
    updated_at timestamptz NOT NULL DEFAULT current_timestamp,
    CONSTRAINT leave_requests_pkey PRIMARY KEY (leave_request_id),
    CONSTRAINT leave_requests_employee_id_fkey
        FOREIGN KEY (employee_id) REFERENCES employees (employee_id)
        ON DELETE RESTRICT,
    CONSTRAINT leave_requests_leave_type_id_fkey
        FOREIGN KEY (leave_type_id) REFERENCES leave_types (leave_type_id)
        ON DELETE RESTRICT,
    CONSTRAINT leave_requests_reviewed_by_fkey
        FOREIGN KEY (reviewed_by) REFERENCES employees (employee_id)
        ON DELETE SET NULL,
    CONSTRAINT leave_requests_date_order_check CHECK (end_date >= start_date),
    CONSTRAINT leave_requests_single_year_check
        CHECK (extract(year FROM start_date) = extract(year FROM end_date)),
    CONSTRAINT leave_requests_requested_days_check CHECK (requested_days > 0),
    CONSTRAINT leave_requests_status_check
        CHECK (status IN ('pending', 'approved', 'rejected', 'cancelled')),
    CONSTRAINT leave_requests_reviewer_not_employee_check
        CHECK (reviewed_by IS NULL OR reviewed_by <> employee_id)
);

CREATE INDEX employees_branch_id_idx ON employees (branch_id);
CREATE INDEX employees_department_id_idx ON employees (department_id);
CREATE INDEX employees_position_id_idx ON employees (position_id);
CREATE INDEX employees_manager_id_idx ON employees (manager_id);
CREATE INDEX attendance_date_idx ON attendance (attendance_date);
CREATE INDEX leave_requests_employee_status_idx ON leave_requests (employee_id, status);
CREATE INDEX leave_requests_dates_idx ON leave_requests (start_date, end_date);
