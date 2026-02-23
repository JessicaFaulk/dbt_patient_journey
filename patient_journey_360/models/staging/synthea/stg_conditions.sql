

{{
    config(
        materialized='incremental',
        unique_key='condition_id',
        incremental_strategy='merge'
    )
}}


select
    id as condition_id,
    subject.patientId as patient_id,
    context.encounterId as encounter_id,
    -- Clinical coding (SNOMED)
    code.coding[SAFE_OFFSET(0)].code as snomed_code,
    code.coding[SAFE_OFFSET(0)].display as condition_description,
    onset.dateTime as diagnosed_at,
    abatement.dateTime as resolved_at, 
    -- Metadata below 
    current_timestamp() as _dbt_updated_at
from {{ source('fhir_synthea', 'condition') }} c
where c.subject.patientId in (select patient_id from {{ ref('int_cohort') }})


{% if is_incremental() %}
  -- This filter only applies on incremental runs
  -- It ensures we only process data newer than the max date already in the table
  and onset.dateTime > (select max(onset.dateTime) from {{ this }})
{% endif %}


