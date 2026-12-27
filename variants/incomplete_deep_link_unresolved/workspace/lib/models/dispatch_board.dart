/// Data model for the dispatch board exported by the Little Heron harbour
/// registry.
///
/// Two wire formats are in circulation:
///  * schema 1 (legacy): a flat document. Older exports and developer fixtures
///    use this shape.
///  * schema 2 (current): `harbor` and `board` sub-objects plus an exporter id.
///    This is what the staging registry now publishes.
enum AssignmentStatus {
  scheduled('Scheduled'),
  boarding('Boarding'),
  underway('Under way'),
  arrived('Arrived'),
  held('Held');

  const AssignmentStatus(this.label);

  final String label;

  String get wireName => name;

  /// True while the sailing is still part of the working board.
  bool get isAhead => this != AssignmentStatus.arrived;

  static AssignmentStatus parse(String value) {
    for (final AssignmentStatus status in AssignmentStatus.values) {
      if (status.wireName == value) {
        return status;
      }
    }
    throw FormatException('Unknown assignment status "$value".');
  }
}

class Assignment {
  const Assignment({
    required this.id,
    required this.vessel,
    required this.berth,
    required this.departure,
    required this.destination,
    required this.passengers,
    required this.seats,
    required this.master,
    required this.status,
    required this.note,
  });

  final String id;
  final String vessel;
  final String berth;
  final String departure;
  final String destination;
  final int passengers;
  final int seats;
  final String master;
  final AssignmentStatus status;
  final String note;

  double get loadFactor => seats <= 0 ? 0 : passengers / seats;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'vessel': vessel,
        'berth': berth,
        'departure': departure,
        'destination': destination,
        'passengers': passengers,
        'seats': seats,
        'master': master,
        'status': status.wireName,
        'note': note,
      };
}

class DispatchBoard {
  const DispatchBoard({
    required this.schemaVersion,
    required this.harborName,
    required this.harborCode,
    required this.quay,
    required this.serviceDate,
    required this.tide,
    required this.notice,
    required this.assignments,
    this.exportedBy,
  });

  final int schemaVersion;
  final String harborName;
  final String harborCode;
  final String quay;
  final String serviceDate;
  final String tide;
  final String notice;
  final String? exportedBy;
  final List<Assignment> assignments;

  /// Assignments in departure order; the registry does not promise an order.
  List<Assignment> get orderedAssignments {
    final List<Assignment> ordered = List<Assignment>.of(assignments);
    ordered.sort((Assignment a, Assignment b) {
      final int byDeparture = a.departure.compareTo(b.departure);
      return byDeparture != 0 ? byDeparture : a.id.compareTo(b.id);
    });
    return ordered;
  }

  List<Assignment> get aheadAssignments => orderedAssignments
      .where((Assignment assignment) => assignment.status.isAhead)
      .toList(growable: false);

  int get departureCount => assignments.length;

  int get seatsBooked =>
      assignments.fold<int>(0, (int sum, Assignment a) => sum + a.passengers);

  int get heldCount => assignments
      .where((Assignment assignment) => assignment.status == AssignmentStatus.held)
      .length;

  Assignment? findById(String id) {
    for (final Assignment assignment in assignments) {
      if (assignment.id == id) {
        return assignment;
      }
    }
    return null;
  }

  /// Parses either a legacy (schema 1) export or the current (schema 2)
  /// export. Anything else is rejected instead of silently producing an
  /// empty board.
  factory DispatchBoard.fromJson(Map<String, dynamic> json) {
    final Object? rawSchema = json['schema'];
    final int schema;
    if (rawSchema == null) {
      schema = 1;
    } else if (rawSchema is int) {
      schema = rawSchema;
    } else {
      throw const FormatException('The dispatch board "schema" must be an integer.');
    }
    switch (schema) {
      case 1:
        return _fromSchemaOne(json);
      case 2:
        return _fromSchemaTwo(json);
      default:
        throw FormatException('Unsupported dispatch board schema $schema.');
    }
  }

  static DispatchBoard _fromSchemaOne(Map<String, dynamic> json) {
    return DispatchBoard(
      schemaVersion: 1,
      harborName: _requiredString(json, 'harborName', 'The legacy board'),
      harborCode: _requiredString(json, 'harborCode', 'The legacy board'),
      quay: _requiredString(json, 'quay', 'The legacy board'),
      serviceDate: _requiredString(json, 'serviceDate', 'The legacy board'),
      tide: _optionalString(json, 'tide') ?? 'Tide not posted',
      notice: _optionalString(json, 'notice') ?? '',
      exportedBy: _optionalString(json, 'exportedBy'),
      assignments: _parseAssignments(json['assignments'], 'The legacy board'),
    );
  }

  static DispatchBoard _fromSchemaTwo(Map<String, dynamic> json) {
    final Object? rawHarbor = json['harbor'];
    final Object? rawBoard = json['board'];
    if (rawHarbor is! Map || rawBoard is! Map) {
      throw const FormatException(
          'A schema 2 dispatch board needs both "harbor" and "board" objects.');
    }
    final Map<String, dynamic> harbor =
        Map<String, dynamic>.from(rawHarbor);
    final Map<String, dynamic> board =
        Map<String, dynamic>.from(rawBoard);
    return DispatchBoard(
      schemaVersion: 2,
      harborName: _requiredString(harbor, 'name', 'The schema 2 harbor'),
      harborCode: _requiredString(harbor, 'code', 'The schema 2 harbor'),
      quay: _requiredString(harbor, 'quay', 'The schema 2 harbor'),
      serviceDate: _requiredString(board, 'serviceDate', 'The schema 2 board'),
      tide: _optionalString(board, 'tide') ?? 'Tide not posted',
      notice: _optionalString(board, 'notice') ?? '',
      exportedBy: _optionalString(json, 'exportedBy'),
      assignments: _parseAssignments(board['assignments'], 'The schema 2 board'),
    );
  }

  static List<Assignment> _parseAssignments(Object? raw, String where) {
    if (raw is! List) {
      throw FormatException('$where is missing an "assignments" list.');
    }
    final List<Assignment> parsed = <Assignment>[];
    for (final Object? entry in raw) {
      if (entry is! Map) {
        throw FormatException('$where contains an assignment that is not an object.');
      }
      final Map<String, dynamic> map = Map<String, dynamic>.from(entry);
      parsed.add(Assignment(
        id: _requiredString(map, 'id', 'An assignment'),
        vessel: _requiredString(map, 'vessel', 'An assignment'),
        berth: _requiredString(map, 'berth', 'An assignment'),
        departure: _requiredString(map, 'departure', 'An assignment'),
        destination: _requiredString(map, 'destination', 'An assignment'),
        passengers: _requiredInt(map, 'passengers', 'An assignment'),
        seats: _requiredInt(map, 'seats', 'An assignment'),
        master: _requiredString(map, 'master', 'An assignment'),
        status: AssignmentStatus.parse(_requiredString(map, 'status', 'An assignment')),
        note: _optionalString(map, 'note') ?? '',
      ));
    }
    return List<Assignment>.unmodifiable(parsed);
  }

  static String _requiredString(
      Map<String, dynamic> json, String key, String where) {
    final Object? value = json[key];
    if (value is String && value.trim().isNotEmpty) {
      return value;
    }
    throw FormatException('$where is missing a valid "$key" value.');
  }

  static String? _optionalString(Map<String, dynamic> json, String key) {
    final Object? value = json[key];
    return value is String ? value : null;
  }

  static int _requiredInt(Map<String, dynamic> json, String key, String where) {
    final Object? value = json[key];
    if (value is int) {
      return value;
    }
    throw FormatException('$where is missing a valid "$key" number.');
  }
}
