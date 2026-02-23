

{{
    config(
        materialized='incremental',
        unique_key='observation_id',
        incremental_strategy='merge'
    )
}}

select
    id as observation_id,
    subject.patientId as patient_id,
    context.encounterId as encounter_id,
    -- Clinical coding (LOINC)
    code.coding[SAFE_OFFSET(0)].code as loinc_code,
    code.coding[SAFE_OFFSET(0)].display as observation_type,
    -- Results (Coalescing numeric and string values)
    coalesce(
        cast(value.quantity.value as string),
        value.codeableConcept.text,
        cast(value.string as string)
    ) as result_value,
    value.quantity.unit as unit,
    effective.dateTime as effective_at, 
    -- Metadata below
    current_timestamp() as _dbt_updated_at
from {{ source('fhir_synthea', 'observation') }} o
where o.subject.patientId in (select patient_id from {{ ref('int_cohort') }})


{% if is_incremental() %}
  -- This filter only applies on incremental runs
  -- It ensures we only process data newer than the max date already in the table
  and effective.dateTime > (select max(effective.dateTime) from {{ this }})
{% endif %}

