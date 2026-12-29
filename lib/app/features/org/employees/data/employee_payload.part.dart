part of 'employees_repository_impl.dart';

extension _EmployeePayload on EmployeeDraft {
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
