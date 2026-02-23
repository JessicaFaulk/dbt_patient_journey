

{{ config(
    materialized='incremental',
    unique_key='patient_id'
) }}

with source as (
    select * from {{ ref('stg_patients') }}
),

-- Add engineered fields, renaming, cleanup
clean as (
    select
        patient_id,
        CAST(birth_date as DATE) as birth_date,
        CAST(death_date as DATE) as death_date,
        gender,
        UPPER(city) as city,
        UPPER(state) as state,
        _dbt_updated_at,
        
        -- Derived field
        date_diff(current_date(), CAST(birth_date as DATE), day) / 365.25 as age
    from source
),

-- Optional deduplication in case upstream sends repeated rows
latest as (
    select *
    from clean
    qualify row_number() over (partition by patient_id order by birth_date desc) = 1
),

gender_join as (
    select
        l.patient_id,
        l.birth_date,
        l.death_date,
        l.gender,
        l.city,
        l.state,
        l._dbt_updated_at,
        l.age,
        g.gender_label
    from latest l
    left join {{ ref('gender_lookup') }} g
        on l.gender = g.gender
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['patient_id']) }} as patient_sk,
        *
    from gender_join
)

select * from final

{% if is_incremental() %}

-- Only update patients that have changed **OR** are new
where patient_id in (
    select patient_id
    from {{ ref('stg_patients') }}
)

{% endif %}

