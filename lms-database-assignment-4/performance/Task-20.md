Task 20 — Developer A vs. Developer B
1. Same result?
Rows returned by A: 419,597   Rows returned by B: 419,597
Both queries ask for the students who have at least one enrollment. Developer A
joins students to enrollments and uses DISTINCT so each student appears once;
Developer B uses EXISTS, which is true as soon as one enrollment exists. Both
returned exactly 419,597 rows, with the same ORDER BY StudentNumber, Id, and —
as the plans below show — SQL Server executed both with the same plan and the
same logical reads.
2. Actual execution plans
!Developer A plan
!Developer B plan
The two actual plans are the same plan. The optimizer rewrote both queries
into: aggregate Enrollments down to one row per StudentId, hash-join that to
StudentProfiles, sort by StudentNumber, Id, and gather the parallel streams.
3. Operators (every operator: what it does, why SQL Server chose it)
Developer A
Index Scan (NonClustered) on identity.StudentProfiles: reads every student
  (Id, StudentNumber) from the index instead of the table, because the query
  needs all students and only those two columns.
Index Scan on delivery.Enrollments: reads StudentId for every enrollment.
  A scan, not a seek, because almost every student has an enrollment, so
  seeking per student would cost more than one pass over the index.
Stream Aggregate + Hash Match Aggregate (with Parallelism Repartition
  Streams between them): partial aggregation per thread, then final
  aggregation, grouping enrollments by StudentId. This is where the DISTINCT
  is implemented: 2,038,870 enrollments collapse to one row per student who
  has at least one enrollment. SQL Server aggregates before the join because
  only StudentId is needed from Enrollments.
Bitmap Create: builds a bitmap of the aggregated StudentIds so the scan of
  StudentProfiles can skip rows that cannot join.
Hash Match (Inner Join): joins the aggregated StudentIds to
  StudentProfiles. A hash join fits because both sides are large and neither
  side is sorted on the join key in a way a merge join could use cheaply.
Parallelism (Repartition Streams): redistributes rows between threads so
  the hash join and aggregation can run in parallel.
Sort: orders the 419,597 result rows by StudentNumber, Id, as ORDER BY
  requires; the hash join does not produce sorted output.
Parallelism (Gather Streams): merges the parallel threads back into one
  stream for the SELECT.
Developer B
Exactly the same operators, for the same reasons. Although EXISTS is logically
a semi-join, the optimizer transformed it into the same
aggregate-then-hash-join plan as Developer A; there is no Left Semi Join
operator in the actual plan, and no per-student seek.
4. Duplicate enrollments (where each plan removes them)
In both plans the duplicates are removed before the join, not after it. The
Stream Aggregate / Hash Match Aggregate groups delivery.Enrollments by
StudentId, so a student with 5 enrollments becomes a single StudentId row
before it ever meets StudentProfiles. The join therefore produces each student
exactly once, and no DISTINCT step is needed after the join.
For Developer A this aggregate is how DISTINCT is implemented. For Developer B
the optimizer chose the same shape for EXISTS instead of stopping at the first
enrollment per student, because with 419,597 of 419,597 students having
enrollments, one pass over Enrollments plus aggregation is cheaper than
419,597 individual lookups.
5. Seek / Scan / Sort / Aggregate (which ones, on which table)
Index Seek: none in either plan.
Index Scan: yes — identity.StudentProfiles (nonclustered index) and
  delivery.Enrollments, in both plans. No Table Scan.
Sort: yes — one Sort operator for ORDER BY StudentNumber, Id, in both plans.
Aggregate: yes — Stream Aggregate (partial) and Hash Match Aggregate
  (final) grouping Enrollments by StudentId, in both plans.
6. STATISTICS IO and TIME
!Developer A statistics
!Developer B statistics
Both queries reported identical reads:
Table 'Enrollments': scan count 9, logical reads 18,541, physical reads 0.
Table 'StudentProfiles': scan count 9, logical reads 2,343, physical reads 0.
Total logical reads: 20,884 for A and 20,884 for B. Physical reads 0
  (everything was already in the buffer cache after warm-up).
Worktable/Workfile appear because of the parallel hash aggregate/join
  (Workfile logical reads 384, physical reads 16) — the same in both.
7. Five runs after warm-up
Run
Order
A elapsed (ms)
B elapsed (ms)
1
A → B
1440
1575
2
B → A
2810
2301
3
A → B
___
___
4
B → A
2201
2872
5
A → B
1441
1487
Avg

___
___
!Five runs results
8. Comparison
Metric
Developer A
Developer B
Returned rows
419,597
419,597
Logical reads
20,884
20,884
Physical reads
0
0
Average CPU time (ms)
___
___
Average elapsed time (ms)
___
___
Main logical operators
Inner Join + Distinct (aggregate)
Semi Join (EXISTS), rewritten by the optimizer
Main physical operators
Index Scans, Stream/Hash Aggregate, Hash Match Inner Join, Sort, Parallelism
Same as A
Estimated subtree cost
___
___
Final conclusion
Same plan, same reads
Same plan, same reads
9. Conclusion
Which one is faster, why, and could it flip if the data grows or the indexes change?
Neither is faster in any meaningful way on this database: SQL Server gave both
queries the identical actual plan, identical logical reads (20,884), and the
elapsed times overlap run to run — the differences are noise from parallelism
and from returning 419,597 rows to SSMS, not from the query shape. The
optimizer was free to rewrite EXISTS and JOIN + DISTINCT into the same
aggregate-then-hash-join because they mean the same thing.
The answer could flip if the data or the indexes change. If only a small
fraction of students had enrollments, EXISTS with an index on
delivery.Enrollments (StudentId) could seek per student and stop at the first
match, while JOIN + DISTINCT would still scan and aggregate all enrollments.
If students had many more enrollments each, aggregating first (what both plans
already do) wins by more. If the StudentId index were removed, both would be
forced into scans and hash operations, and again the two shapes would most
likely collapse into one plan. The result is therefore a property of this
data, these indexes and this execution plan, not a law about the two query
shapes.