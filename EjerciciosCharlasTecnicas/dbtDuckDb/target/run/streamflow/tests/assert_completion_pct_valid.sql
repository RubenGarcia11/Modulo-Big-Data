
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  select *
from "streamflow"."main"."int_valid_streams"
where completion_pct < 0
   or completion_pct > 100
  
  
      
    ) dbt_internal_test