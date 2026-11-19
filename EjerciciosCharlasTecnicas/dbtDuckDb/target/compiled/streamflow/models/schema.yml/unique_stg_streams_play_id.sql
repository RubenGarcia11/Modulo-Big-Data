
    
    

select
    play_id as unique_field,
    count(*) as n_records

from "streamflow"."main"."stg_streams"
where play_id is not null
group by play_id
having count(*) > 1


