
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select play_id
from "streamflow"."main"."stg_streams"
where play_id is null



  
  
      
    ) dbt_internal_test