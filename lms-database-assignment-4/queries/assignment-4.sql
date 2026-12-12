-- Task 01

SELECT
    c.Code AS Code,
    UPPER(c.Title) AS Course,
    d.Name AS Department,
    CAST(c.CreditHours AS INT) AS CreditHours,
    CAST(c.Price AS DECIMAL(10, 2)) AS Price
FROM academic.Courses AS c
INNER JOIN academic.Departments AS d
    ON d.Id = c.DepartmentId
WHERE c.IsActive = 1
ORDER BY c.Price DESC, c.Code ASC;


-- Task 02

SELECT
    d.Code AS DeptCode,
    d.Name AS Department,
    c.Code AS CourseCode,
    COALESCE(c.Title, N'No Courses Available') AS Course
FROM academic.Departments AS d
LEFT JOIN academic.Courses AS c
    ON c.DepartmentId = d.Id
ORDER BY d.Name ASC, c.Title ASC;


-- Task 03

SELECT
    s.StudentNumber AS StudentNo,
    CONCAT(u.FirstName, N' ', u.LastName) AS FullName,
    u.Email AS Email,
    COALESCE(u.PhoneNumber, N'Not Provided') AS Phone,
    s.AdmissionDate AS Admitted,
    DATEDIFF(DAY, s.AdmissionDate, CAST(SYSUTCDATETIME() AS DATE)) AS DaysSinceAdmission,
    CAST(s.CurrentGpa AS DECIMAL(5, 2)) AS GPA
FROM [identity].StudentProfiles AS s
INNER JOIN [identity].Users AS u
    ON u.Id = s.UserId
ORDER BY s.AdmissionDate DESC, s.StudentNumber ASC;

-- Task 04

SELECT
    c.Code AS Code,
    c.Title AS Course,
    CAST(c.CreditHours AS INT) AS CreditHours,
    CAST(c.Price AS DECIMAL(10, 2)) AS Price
FROM academic.Courses AS c
WHERE c.IsActive = 1
  AND NOT EXISTS
      (
          SELECT 1
          FROM content.CourseModules AS m
          WHERE m.CourseId = c.Id
      )
ORDER BY c.CreditHours DESC, c.Title ASC;

-- Task 05
SELECT
    s.StudentNumber AS StudentNo,
    i.InvoiceNumber AS Invoice,
    CAST(i.TotalAmount AS DECIMAL(10, 2)) AS Total,
    CAST(i.PaidAmount AS DECIMAL(10, 2)) AS Paid,
    CAST(i.TotalAmount - i.PaidAmount AS DECIMAL(10, 2)) AS Remaining,
    i.DueAtUtc AS DueUtc,
    DATEDIFF(DAY, CAST(SYSUTCDATETIME() AS DATE), CAST(i.DueAtUtc AS DATE)) AS DaysUntilDue
FROM finance.Invoices AS i
INNER JOIN [identity].StudentProfiles AS s
    ON s.Id = i.StudentId
WHERE i.PaidAmount < i.TotalAmount
ORDER BY Remaining DESC, i.InvoiceNumber ASC;

-- Task 06

SELECT
    i.InvoiceNumber AS Invoice,
    CAST(i.TotalAmount AS DECIMAL(10, 2)) AS InvoiceTotal,
    CAST(COALESCE(p.Amount, 0) AS DECIMAL(10, 2)) AS Payment,
    p.PaidAtUtc AS PaidAtUtc,
    CASE
        WHEN p.Id IS NULL THEN N'No Qualifying Payment'
        ELSE N'Payment Recorded'
    END AS Status
FROM finance.Invoices AS i
LEFT JOIN finance.Payments AS p
    ON p.InvoiceId = i.Id
   AND p.Amount >= 500
ORDER BY i.InvoiceNumber ASC, p.PaidAtUtc DESC;

-- Task 07

SELECT
    c.Title AS Course,
    CONCAT(c.Code, N'-', sec.SectionCode) AS Section,
    t.Name AS Term,
    sec.Capacity AS Seats,
    DATEDIFF(DAY, t.StartDate, t.EndDate) AS TermLengthDays
FROM delivery.Sections AS sec
INNER JOIN academic.Courses AS c
    ON c.Id = sec.CourseId
INNER JOIN delivery.AcademicTerms AS t
    ON t.Id = sec.TermId
WHERE c.IsActive = 1
ORDER BY t.StartDate DESC, Section ASC;



-- Task 08

SELECT
    s.StudentNumber AS StudentNo,
    CONCAT(u.FirstName, N' ', u.LastName) AS FullName,
    sec.SectionCode AS Section,
    e.EnrolledAtUtc AS EnrolledAtUtc,
    CAST(e.FinalScore AS DECIMAL(10, 2)) AS FinalScore,
    COALESCE(e.FinalGrade, N'Pending') AS Grade
FROM delivery.Enrollments AS e
INNER JOIN [identity].StudentProfiles AS s
    ON s.Id = e.StudentId
INNER JOIN [identity].Users AS u
    ON u.Id = s.UserId
INNER JOIN delivery.Sections AS sec
    ON sec.Id = e.SectionId
ORDER BY e.FinalScore DESC, s.StudentNumber ASC;

-- Task 09

SELECT
    c.Title AS Course,
    m.Title AS Module,
    l.Title AS Lesson,
    COALESCE(l.EstimatedMinutes, 0) AS Minutes,
    CASE
        WHEN m.Id IS NULL THEN N'Module Missing'
        WHEN l.Id IS NULL THEN N'Lesson Missing'
        WHEN l.IsPublished = 1 THEN N'Ready'
        ELSE N'Draft'
    END AS Status
FROM academic.Courses AS c
LEFT JOIN content.CourseModules AS m
    ON m.CourseId = c.Id
LEFT JOIN content.Lessons AS l
    ON l.ModuleId = m.Id
ORDER BY c.Title ASC, m.SortOrder ASC, l.SortOrder ASC;

-- Task 10

SELECT
    ip.EmployeeNumber AS EmployeeNo,
    CONCAT(u.FirstName, N' ', u.LastName) AS Instructor,
    ip.AcademicTitle AS Title,
    c.Title AS Course,
    sec.SectionCode AS Section,
    DATEDIFF(MONTH, ip.HireDate, CAST(SYSUTCDATETIME() AS DATE)) AS MonthsOfService,
    CASE
        WHEN si.IsPrimary = 1 THEN N'Lead Instructor'
        ELSE N'Supporting Instructor'
    END AS Responsibility
FROM [identity].InstructorProfiles AS ip
INNER JOIN [identity].Users AS u
    ON u.Id = ip.UserId
INNER JOIN delivery.SectionInstructors AS si
    ON si.InstructorId = ip.Id
INNER JOIN delivery.Sections AS sec
    ON sec.Id = si.SectionId
INNER JOIN academic.Courses AS c
    ON c.Id = sec.CourseId
ORDER BY ip.HireDate ASC, Instructor ASC, c.Title ASC, sec.SectionCode ASC;

-- Task 11
-- Academic Results: each enrollment against its own course pass mark.
-- No score yet = NULL difference and Pending, not Failed.
SELECT
    s.StudentNumber AS StudentNo,
    CONCAT(u.FirstName, N' ', u.LastName) AS Name,
    c.Code AS Code,
    c.Title AS Course,
    sec.SectionCode AS Section,
    CAST(c.PassingScore AS DECIMAL(10, 2)) AS PassMark,
    CAST(e.FinalScore AS DECIMAL(10, 2)) AS Score,
    CAST(e.FinalScore - c.PassingScore AS DECIMAL(10, 2)) AS Difference,
    CASE
        WHEN e.FinalScore IS NULL THEN N'Pending'
        WHEN e.FinalScore >= c.PassingScore THEN N'Passed'
        ELSE N'Failed'
    END AS Result
FROM delivery.Enrollments AS e
INNER JOIN [identity].StudentProfiles AS s
    ON s.Id = e.StudentId
INNER JOIN [identity].Users AS u
    ON u.Id = s.UserId
INNER JOIN delivery.Sections AS sec
    ON sec.Id = e.SectionId
INNER JOIN academic.Courses AS c
    ON c.Id = sec.CourseId
ORDER BY c.Title ASC, e.FinalScore DESC, s.StudentNumber ASC;



-- Task 12
SELECT
    c.Title AS Course,
    sec.SectionCode AS Section,
    sec.Capacity AS Capacity,
    COUNT(e.Id) AS SeatsTaken,
    sec.Capacity - COUNT(e.Id) AS SeatsLeft,
    CAST(COUNT(e.Id) * 100.0 / NULLIF(sec.Capacity, 0) AS DECIMAL(10, 2)) AS OccupancyPercent
FROM delivery.Sections AS sec
INNER JOIN academic.Courses AS c
    ON c.Id = sec.CourseId
INNER JOIN delivery.Enrollments AS e
    ON e.SectionId = sec.Id
INNER JOIN ref.EnrollmentStatuses AS st
    ON st.Id = e.EnrollmentStatusId
WHERE c.IsActive = 1
  AND st.CountsTowardCapacity = 1
GROUP BY c.Title, sec.Id, sec.SectionCode, sec.Capacity
HAVING COUNT(e.Id) >= 20
ORDER BY OccupancyPercent DESC, sec.SectionCode ASC;


-- Task 13

SELECT
    c.Code AS Code,
    c.Title AS Course,
    COUNT(e.FinalScore) AS Graded,
    CAST(MAX(e.FinalScore) AS DECIMAL(10, 2)) AS Highest,
    CAST(MIN(e.FinalScore) AS DECIMAL(10, 2)) AS Lowest,
    CAST(AVG(e.FinalScore) AS DECIMAL(10, 2)) AS Average,
    SUM(CASE WHEN e.FinalScore >= c.PassingScore THEN 1 ELSE 0 END) AS Passed,
    SUM(CASE WHEN e.FinalScore <  c.PassingScore THEN 1 ELSE 0 END) AS Failed
FROM academic.Courses AS c
INNER JOIN delivery.Sections AS sec
    ON sec.CourseId = c.Id
INNER JOIN delivery.Enrollments AS e
    ON e.SectionId = sec.Id
WHERE c.IsActive = 1
  AND e.FinalScore IS NOT NULL
GROUP BY c.Id, c.Code, c.Title, c.PassingScore
HAVING COUNT(e.FinalScore) >= 10
   AND AVG(e.FinalScore) >= 85
ORDER BY AVG(e.FinalScore) DESC, c.Code ASC;

-- Task 14

SELECT
    YEAR(e.EnrolledAtUtc) AS [Year],
    MONTH(e.EnrolledAtUtc) AS MonthNumber,
    FORMAT(e.EnrolledAtUtc, 'MMMM', 'en-US') AS [Month],
    COUNT(*) AS Enrollments,
    COUNT(DISTINCT e.StudentId) AS Students,
    COUNT(DISTINCT sec.CourseId) AS Courses
FROM delivery.Enrollments AS e
INNER JOIN delivery.Sections AS sec
    ON sec.Id = e.SectionId
WHERE e.EnrolledAtUtc >= DATEFROMPARTS(YEAR(SYSUTCDATETIME()), 1, 1)
  AND e.EnrolledAtUtc <  DATEADD(YEAR, 1, DATEFROMPARTS(YEAR(SYSUTCDATETIME()), 1, 1))
GROUP BY
    YEAR(e.EnrolledAtUtc),
    MONTH(e.EnrolledAtUtc),
    FORMAT(e.EnrolledAtUtc, 'MMMM', 'en-US')
HAVING COUNT(*) >= 20
ORDER BY [Year] ASC, MonthNumber ASC;


-- Task 15

SELECT
    c.Code AS Code,
    c.Title AS Course,
    CAST(c.Price AS DECIMAL(10, 2)) AS Price
FROM academic.Courses AS c
WHERE c.IsActive = 1
  AND c.Price >
      (
          SELECT AVG(c2.Price)
          FROM academic.Courses AS c2
          WHERE c2.IsActive = 1
      )
ORDER BY c.Price DESC, c.Code ASC;

-- Task 16

SELECT
    c.Code AS Code,
    c.Title AS Course,
    CAST(c.CreditHours AS INT) AS CreditHours,
    CAST(c.Price AS DECIMAL(10, 2)) AS Price
FROM academic.Courses AS c
WHERE c.IsActive = 1
  AND c.CreditHours IN
      (
          SELECT TOP (2) c2.CreditHours
          FROM academic.Courses AS c2
          WHERE c2.IsActive = 1
          GROUP BY c2.CreditHours
          ORDER BY c2.CreditHours DESC
      )
ORDER BY c.CreditHours DESC, c.Price DESC, c.Code ASC;

-- Task 17

SELECT
    c.Code AS Code,
    c.Title AS Course,
    CAST(c.CreditHours AS INT) AS CreditHours,
    CAST(c.Price AS DECIMAL(10, 2)) AS Price
FROM academic.Courses AS c
WHERE c.IsActive = 1
  AND c.Price =
      (
          SELECT MAX(c2.Price)
          FROM academic.Courses AS c2
          WHERE c2.IsActive = 1
            AND c2.Price <
                (
                    SELECT MAX(c3.Price)
                    FROM academic.Courses AS c3
                    WHERE c3.IsActive = 1
                )
      )
ORDER BY c.CreditHours DESC, c.Title ASC, c.Code ASC;

-- Task 18

SELECT
    UPPER(d.Name) AS Department,
    c.Code AS Code,
    c.Title AS Course,
    CAST(c.Price AS DECIMAL(10, 2)) AS Price
FROM academic.Courses AS c
INNER JOIN academic.Departments AS d
    ON d.Id = c.DepartmentId
WHERE c.IsActive = 1
  AND c.Price =
      (
          SELECT MAX(c2.Price)
          FROM academic.Courses AS c2
          WHERE c2.IsActive = 1
            AND c2.DepartmentId = c.DepartmentId
      )
ORDER BY d.Name ASC, c.Title ASC, c.Code ASC;

-- Task 19

SELECT
    d.Name AS Department,
    COUNT(*) AS GradedCourses,
    CAST(AVG(ca.CourseAverage) AS DECIMAL(10, 2)) AS DepartmentAverage
FROM
(
    SELECT
        c.Id AS CourseId,
        c.DepartmentId AS DepartmentId,
        AVG(e.FinalScore) AS CourseAverage
    FROM academic.Courses AS c
    INNER JOIN delivery.Sections AS sec
        ON sec.CourseId = c.Id
    INNER JOIN delivery.Enrollments AS e
        ON e.SectionId = sec.Id
    WHERE e.FinalScore IS NOT NULL
    GROUP BY c.Id, c.DepartmentId
) AS ca
INNER JOIN academic.Departments AS d
    ON d.Id = ca.DepartmentId
GROUP BY d.Id, d.Name
ORDER BY AVG(ca.CourseAverage) DESC, d.Name ASC;

-- Task 20

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-- Developer A
SELECT DISTINCT
    s.Id,
    s.StudentNumber
FROM identity.StudentProfiles AS s
INNER JOIN delivery.Enrollments AS e
    ON e.StudentId = s.Id
ORDER BY s.StudentNumber, s.Id;

-- Developer B
SELECT
    s.Id,
    s.StudentNumber
FROM identity.StudentProfiles AS s
WHERE EXISTS
(
    SELECT 1
    FROM delivery.Enrollments AS e
    WHERE e.StudentId = s.Id
)
ORDER BY s.StudentNumber, s.Id;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;