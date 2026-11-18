enum Plan {
  free('FREE', 'Free'),
  premium('PREMIUM', 'Premium');

  const Plan(this.apiName, this.label);

  final String apiName;

  final String label;

  static Plan? fromApi(Object? value) {
    for (final plan in values) {
      if (plan.apiName == value) return plan;
    }
    return null;
  }
}
