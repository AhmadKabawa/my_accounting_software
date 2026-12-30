part of 'employees_repository_impl.dart';

extension _EmployeePayload on EmployeeDraft {
  Map<String, Object?> get createFields => {
    'p_request': requestId,
    'p_branch': branch,
    'p_party_id': linkPartyId,
    'p_name': linkPartyId == null ? name.trim() : null,
    'p_phone': linkPartyId == null ? phone?.trim() : null,
    'p_employee_code': code?.trim(),
    'p_job_title': job?.trim(),
    'p_hire_date': hireDate == null ? null : DateOnly.toApiString(hireDate!),
    'p_active': active,
  };

  Map<String, Object?> get personFields => {
    'name': name.trim(),
    'phone': phone?.trim(),
  };
  Map<String, Object?> get workFields => {
    'employee_code': code?.trim(),
    'job_title': job?.trim(),
    'branch_id': branch,
    'hire_date': hireDate == null ? null : DateOnly.toApiString(hireDate!),
    'is_active': active,
  };
}
