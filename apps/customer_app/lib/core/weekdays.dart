/// ISO weekday numbers used by subscriptions: 1 = Mon … 7 = Sun.
const weekdayNames = {1: 'Mon', 2: 'Tue', 3: 'Wed', 4: 'Thu', 5: 'Fri', 6: 'Sat', 7: 'Sun'};

String freqLabel(String type, List<int> days) => switch (type) {
  'daily' => 'Every day',
  'alternate' => 'Every other day',
  'weekdays' => days.map((d) => weekdayNames[d]).join(', '),
  _ => type,
};
