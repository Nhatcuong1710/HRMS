-- Illustrative schema subset (matches the portfolio ERD). SQLite syntax. Synthetic data only.
CREATE TABLE Employee(employee_id INTEGER PRIMARY KEY, employee_code TEXT UNIQUE, full_name TEXT, manager_id INTEGER REFERENCES Employee);
CREATE TABLE LeaveType(leave_type_id INTEGER PRIMARY KEY, name TEXT UNIQUE, requires_balance INTEGER);
CREATE TABLE LeaveBalance(balance_id INTEGER PRIMARY KEY, employee_id INTEGER REFERENCES Employee, leave_type_id INTEGER REFERENCES LeaveType, year INTEGER, entitled_days REAL, adjusted_days REAL, used_days REAL, UNIQUE(employee_id,leave_type_id,year));
CREATE TABLE LeaveRequest(request_id INTEGER PRIMARY KEY, employee_id INTEGER REFERENCES Employee, leave_type_id INTEGER REFERENCES LeaveType, approver_id INTEGER REFERENCES Employee, start_date TEXT, end_date TEXT, total_days REAL, status TEXT CHECK(status IN('PENDING','APPROVED','REJECTED','CANCELLED')), created_at TEXT);
-- No UNIQUE(employee_id, work_date) here on purpose, so Q3 can test imported / unconstrained data.
CREATE TABLE AttendanceRecord(attendance_id INTEGER PRIMARY KEY, employee_id INTEGER REFERENCES Employee, work_date TEXT, check_in_at TEXT, check_out_at TEXT, status TEXT);
INSERT INTO Employee VALUES(2,'EMP-002','Sample Manager B',NULL),(1,'EMP-001','Sample Employee A',2),(4,'EMP-004','Sample Employee D',2);
INSERT INTO LeaveType VALUES(1,'Annual',1),(2,'Sick',1);
INSERT INTO LeaveBalance VALUES(1,1,1,2026,12,0,3),(2,1,2,2026,10,0,1),(3,4,1,2026,12,0,2);
INSERT INTO LeaveRequest VALUES(1001,1,1,2,'2026-10-12','2026-10-13',2,'PENDING','2026-10-05 09:10'),(987,1,1,2,'2026-09-14','2026-09-14',1,'APPROVED','2026-09-07 10:00'),(1002,4,1,2,'2026-10-19','2026-10-19',1,'PENDING','2026-10-05 11:00');
INSERT INTO AttendanceRecord VALUES(1,1,'2026-10-01','08:31',NULL,'MISSING_PUNCH'),(2,1,'2026-10-02','08:28','17:35','REVIEWED'),(3,1,'2026-10-05','08:42','17:20','COMPLETE'),(4,4,'2026-10-02','08:50',NULL,'MISSING_PUNCH'),(5,4,'2026-10-05','08:30','17:30','COMPLETE'),(6,4,'2026-10-05','08:33',NULL,'OPEN');

-- Q1 – Leave requests of one employee: Lists a person’s requests with type and status.
SELECT r.request_id, t.name AS type, r.start_date,
       r.total_days, r.status
FROM LeaveRequest r
JOIN LeaveType t ON t.leave_type_id = r.leave_type_id
WHERE r.employee_id = 1
ORDER BY r.start_date DESC;

-- Q2 – Leave balance with pending days: Derives available = entitled + adjusted − used − pending.
SELECT e.employee_code, t.name AS type,
  b.entitled_days + b.adjusted_days - b.used_days
  - COALESCE(SUM(r.total_days),0) AS available
FROM LeaveBalance b
JOIN Employee e  ON e.employee_id = b.employee_id
JOIN LeaveType t ON t.leave_type_id = b.leave_type_id
LEFT JOIN LeaveRequest r ON r.employee_id=b.employee_id
  AND r.leave_type_id=b.leave_type_id AND r.status='PENDING'
  AND substr(r.start_date,1,4)=CAST(b.year AS TEXT)
WHERE b.year = 2026 AND e.employee_id = 1
GROUP BY b.balance_id;

-- Q3 – Duplicate attendance records: Finds more than one record per employee per work date.
SELECT employee_id, work_date, COUNT(*) AS records
FROM AttendanceRecord
GROUP BY employee_id, work_date
HAVING COUNT(*) > 1;

-- Q4 – Missing check-out: Finds past records with a check-in and no check-out.
SELECT e.employee_code, a.work_date, a.check_in_at, a.status
FROM AttendanceRecord a
JOIN Employee e ON e.employee_id = a.employee_id
WHERE a.check_in_at IS NOT NULL
  AND a.check_out_at IS NULL
  AND a.work_date < '2026-10-06'
ORDER BY a.work_date;

-- Q5 – Attendance record totals: Counts records and complete pairs per employee for a period.
SELECT e.employee_code, COUNT(*) AS total_records,
  SUM(CASE WHEN a.check_out_at IS NOT NULL THEN 1 ELSE 0 END)
    AS with_check_out
FROM AttendanceRecord a
JOIN Employee e ON e.employee_id = a.employee_id
WHERE a.work_date BETWEEN '2026-10-01' AND '2026-10-31'
GROUP BY e.employee_code;

-- Q6 – Pending approvals: Lists pending requests by approver, oldest first.
SELECT r.request_id, e.full_name AS employee,
       m.full_name AS approver, r.created_at
FROM LeaveRequest r
JOIN Employee e ON e.employee_id = r.employee_id
LEFT JOIN Employee m ON m.employee_id = r.approver_id
WHERE r.status = 'PENDING'
ORDER BY r.created_at;
