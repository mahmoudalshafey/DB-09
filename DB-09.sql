USE Hospital;
GO

/* =====================================================================
   PART 1 — TRANSACTIONS
   ===================================================================== */

/* ===== Q1 — Commit a patient update ===== */
BEGIN TRANSACTION;

UPDATE Patients
SET WardId = 2
WHERE PatientId = 1;

COMMIT TRANSACTION;
GO

/* ===== Q2 — Rollback a consultant salary update ===== */
BEGIN TRANSACTION;

UPDATE Consultants
SET Salary = Salary + 5000
WHERE ConsultantId = 1;

SELECT ConsultantId, Salary FROM Consultants WHERE ConsultantId = 1;  -- inside tx: increased

ROLLBACK TRANSACTION;

SELECT ConsultantId, Salary FROM Consultants WHERE ConsultantId = 1;  -- original value again
GO

/* ===== Q3 — Commit multiple related updates ===== */
BEGIN TRANSACTION;

UPDATE Patients
SET WardId = 3
WHERE PatientId = 1;

UPDATE Nurses
SET WardId = 3
WHERE [Number] = 1;

COMMIT TRANSACTION;
GO

/* ===== Q4 — Savepoint ===== */
BEGIN TRANSACTION;

UPDATE Patients
SET WardId = 2
WHERE PatientId = 1;

SAVE TRANSACTION PatientUpdate;

UPDATE Patients
SET Name = 'Temporary Patient Name'
WHERE PatientId = 1;

ROLLBACK TRANSACTION PatientUpdate;   -- undoes only the name change

COMMIT TRANSACTION;                   -- ward change stays

SELECT PatientId, Name, WardId FROM Patients WHERE PatientId = 1;
GO

/* ===== Q5 — Transaction with TRY...CATCH ===== */
BEGIN TRY
    BEGIN TRANSACTION;

    UPDATE Consultants
    SET Salary = Salary + 3000
    WHERE ConsultantId = 1;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    SELECT ERROR_NUMBER()  AS ErrorNumber,
           ERROR_MESSAGE() AS ErrorMessage;
END CATCH;
GO

/* =====================================================================
   PART 2 — VIEWS
   ===================================================================== */

/* ===== Q6 — Consultant patient statistics ===== */
CREATE VIEW vw_ConsultantPatientStatistics
AS
SELECT  c.ConsultantId,
        c.Name              AS ConsultantName,
        c.Salary,
        COUNT(a.PatientId)  AS PatientCount
FROM Consultants AS c
LEFT JOIN PatientConsultantAssignments AS a
       ON a.ConsultantId = c.ConsultantId
GROUP BY c.ConsultantId, c.Name, c.Salary;
GO

/* ===== Q7 — Consultants with more than 5 patients ===== */
SELECT *
FROM vw_ConsultantPatientStatistics
WHERE PatientCount > 5;
GO

/* ===== Q8 — Indexed aggregate view ===== */
CREATE VIEW dbo.vw_IndexedConsultantPatientCount
WITH SCHEMABINDING
AS
SELECT  ConsultantId,
        COUNT_BIG(*) AS PatientCount
FROM dbo.PatientConsultantAssignments
GROUP BY ConsultantId;
GO

CREATE UNIQUE CLUSTERED INDEX UCIX_vw_IndexedConsultantPatientCount
ON dbo.vw_IndexedConsultantPatientCount (ConsultantId);
GO

/* ===== Q9 — Query the indexed view ===== */
SELECT ConsultantId, PatientCount
FROM dbo.vw_IndexedConsultantPatientCount WITH (NOEXPAND)
WHERE PatientCount > 5;
GO

/* ===== Q10 — All views: name, creation date, modification date ===== */
SELECT  name        AS ViewName,
        create_date AS CreationDate,
        modify_date AS ModificationDate
FROM sys.views
ORDER BY name;
GO

/* ===== Q11 — View definition ===== */
SELECT OBJECT_DEFINITION(OBJECT_ID('dbo.vw_PatientInformation')) AS ViewDefinition;
-- or:
EXEC sp_helptext 'vw_PatientInformation';
GO

/* ===== Q12 — Alter a view ===== */
ALTER VIEW vw_PatientInformation
AS
SELECT  PatientId,
        Name AS PatientName,
        DOB
FROM Patients;
GO

/* ===== Q13 — Drop a view ===== */
DROP VIEW vw_ConsultantSalary;
GO

/* ===== Q14 — Patient hospital report (LEFT JOINs) ===== */
CREATE VIEW vw_PatientHospitalReport
AS
SELECT  p.PatientId,
        p.Name  AS PatientName,
        p.DOB,
        w.Name  AS WardName,
        c.Name  AS ConsultantName
FROM Patients AS p
LEFT JOIN Wards AS w
       ON w.WardId = p.WardId
LEFT JOIN PatientConsultantAssignments AS a
       ON a.PatientId = p.PatientId
LEFT JOIN Consultants AS c
       ON c.ConsultantId = a.ConsultantId;
GO

/* ===== Q15 — Patients that have a consultant ===== */
SELECT *
FROM vw_PatientHospitalReport
WHERE ConsultantName IS NOT NULL;
GO

/* ===== Q16 — Patients in a specific ward ===== */
DECLARE @WardName NVARCHAR(100) = N'Cardiology';   -- change as needed

SELECT PatientName, WardName, ConsultantName
FROM vw_PatientHospitalReport
WHERE WardName = @WardName;
GO

/* ===== Q17 — Consultant with the most patients ===== */
SELECT TOP (1) WITH TIES *
FROM vw_ConsultantPatientStatistics
ORDER BY PatientCount DESC;
GO

/* ===== Q18 — Patients older than 60 ===== */
SELECT *
FROM vw_PatientAgeInformation
WHERE Age > 60;
GO

/* ===== Q19 — Consultants by patient count, high to low ===== */
SELECT *
FROM vw_ConsultantPatientStatistics
ORDER BY PatientCount DESC;
GO

/* ===== Q20 — Number of patients per ward ===== */
SELECT WardName, COUNT(*) AS PatientCount
FROM vw_PatientWardInformation
GROUP BY WardName;
GO

/* ===== Q21 — Indexed views ===== */
SELECT  s.name      AS SchemaName,
        v.name      AS ViewName,
        i.name      AS IndexName,
        i.type_desc AS IndexType
FROM sys.views   AS v
JOIN sys.schemas AS s ON s.schema_id = v.schema_id
JOIN sys.indexes AS i ON i.object_id = v.object_id
WHERE i.index_id > 0
ORDER BY s.name, v.name, i.name;
GO
