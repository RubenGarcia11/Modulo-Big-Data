
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    

select
    artist as unique_field,
    count(*) as n_records

from "streamflow"."main"."artist_metrics"
where artist is not null
group by artist
having count(*) > 1



  
  
      
    ) dbt_internal_test