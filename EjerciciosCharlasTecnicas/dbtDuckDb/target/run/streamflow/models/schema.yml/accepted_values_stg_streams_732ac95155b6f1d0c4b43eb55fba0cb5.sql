
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    

with all_values as (

    select
        device as value_field,
        count(*) as n_records

    from "streamflow"."main"."stg_streams"
    group by device

)

select *
from all_values
where value_field not in (
    'mobile','desktop','tv','unknown'
)



  
  
      
    ) dbt_internal_test