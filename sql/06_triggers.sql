BEGIN;

CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at := clock_timestamp();
    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER branches_set_updated_at
BEFORE UPDATE ON branches
FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE OR REPLACE TRIGGER departments_set_updated_at
BEFORE UPDATE ON departments
FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE OR REPLACE TRIGGER positions_set_updated_at
BEFORE UPDATE ON positions
FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE OR REPLACE TRIGGER employees_set_updated_at
BEFORE UPDATE ON employees
FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE OR REPLACE TRIGGER attendance_set_updated_at
BEFORE UPDATE ON attendance
FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE OR REPLACE TRIGGER leave_types_set_updated_at
BEFORE UPDATE ON leave_types
FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE OR REPLACE TRIGGER leave_balances_set_updated_at
BEFORE UPDATE ON leave_balances
FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE OR REPLACE TRIGGER leave_requests_set_updated_at
BEFORE UPDATE ON leave_requests
FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE OR REPLACE FUNCTION sync_leave_balance()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF OLD.status = NEW.status
           AND OLD.employee_id = NEW.employee_id
           AND OLD.leave_type_id = NEW.leave_type_id
           AND EXTRACT(YEAR FROM OLD.start_date) = EXTRACT(YEAR FROM NEW.start_date)
           AND OLD.requested_days = NEW.requested_days THEN
            RETURN NULL;
        END IF;
    END IF;

    IF TG_OP IN ('UPDATE', 'DELETE') AND OLD.status = 'approved' THEN
        UPDATE leave_balances
        SET used_days = used_days - OLD.requested_days
        WHERE employee_id = OLD.employee_id
          AND leave_type_id = OLD.leave_type_id
          AND balance_year = EXTRACT(YEAR FROM OLD.start_date)::smallint
          AND used_days >= OLD.requested_days;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Cannot restore leave for request %: missing or inconsistent balance',
                OLD.leave_request_id;
        END IF;
    END IF;

    IF TG_OP IN ('INSERT', 'UPDATE') AND NEW.status = 'approved' THEN
        UPDATE leave_balances
        SET used_days = used_days + NEW.requested_days
        WHERE employee_id = NEW.employee_id
          AND leave_type_id = NEW.leave_type_id
          AND balance_year = EXTRACT(YEAR FROM NEW.start_date)::smallint
          AND allocated_days - used_days >= NEW.requested_days;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Missing or insufficient leave balance for employee %, type %, year %, requested days %',
                NEW.employee_id, NEW.leave_type_id, EXTRACT(YEAR FROM NEW.start_date), NEW.requested_days;
        END IF;
    END IF;

    RETURN NULL;
END;
$$;

CREATE OR REPLACE TRIGGER leave_requests_sync_balance
AFTER INSERT OR UPDATE OR DELETE ON leave_requests
FOR EACH ROW EXECUTE FUNCTION sync_leave_balance();

COMMIT;
