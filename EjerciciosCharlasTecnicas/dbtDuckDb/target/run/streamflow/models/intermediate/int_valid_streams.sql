
  
  create view "streamflow"."main"."int_valid_streams__dbt_tmp" as (
    

select
    *,
    round(
        100.0 * played_seconds / track_duration_s,
        1
    ) as completion_pct
from "streamflow"."main"."stg_streams"
where played_seconds >= 30
  and played_seconds <= track_duration_s
  );
