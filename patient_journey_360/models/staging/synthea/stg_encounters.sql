

{{
    config(
        materialized='incremental',
        unique_key='encounter_id',
        incremental_strategy='merge'
    )
}}


select
    id as encounter_id,
    subject.patientId as patient_id,
    class.code as encounter_class,
    -- FIX: Casting Strings to Timestamps for BigQuery math
    safe.parse_timestamp('%Y-%m-%dT%H:%M:%SZ', period.start) as start_timestamp,
    safe.parse_timestamp('%Y-%m-%dT%H:%M:%SZ', period.end) as end_timestamp,
    -- Metric: Length of Stay in Minutes
    timestamp_diff(
        safe.parse_timestamp('%Y-%m-%dT%H:%M:%SZ', period.end), 
        safe.parse_timestamp('%Y-%m-%dT%H:%M:%SZ', period.start), 
        MINUTE) as duration_minutes, 
    -- Metadata below
    current_timestamp() as _dbt_updated_at
from {{ source('fhir_synthea', 'encounter') }} e

-- only records from the cohort are returned
where e.subject.patientId in (select patient_id from {{ ref('int_cohort') }})

{% if is_incremental() %}
  -- This filter only applies on incremental runs
  -- It ensures we only process data newer than the max date already in the table
  and safe.parse_timestamp('%Y-%m-%dT%H:%M:%SZ', period.start) > (select max(safe.parse_timestamp('%Y-%m-%dT%H:%M:%SZ', period.start)) from {{ this }})
{% endif %}

