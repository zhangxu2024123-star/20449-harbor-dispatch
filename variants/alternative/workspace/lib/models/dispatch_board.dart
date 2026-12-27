/// Alternative correct implementation: both wire schemas are flattened into one
/// canonical map and parsed by a single code path (rather than two builders).
enum AssignmentStatus {
  scheduled('Scheduled'),
  boarding('Boarding'),
  underway('Under way'),
  arrived('Arrived'),
  held('Held');

  const AssignmentStatus(this.label);

  final String label;

  String get wireName => name;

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

  List<Assignment> get orderedAssignments {
    final List<Assignment> ordered = List<Assignment>.of(assignments);
    ordered.sort((Assignment a, Assignment b) {
      final int byTime = a.departure.compareTo(b.departure);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
    return ordered;
  }

  List<Assignment> get aheadAssignments => orderedAssignments
      .where((Assignment assignment) => assignment.status.isAhead)
      .toList(growable: false);

  int get departureCount => assignments.length;

  int get seatsBooked =>
      assignments.fold<int>(0, (int total, Assignment a) => total + a.passengers);

  int get heldCount =>
      assignments.where((Assignment a) => a.status == AssignmentStatus.held).length;

  Assignment? findById(String id) {
    for (final Assignment assignment in assignments) {
      if (assignment.id == id) {
        return assignment;
      }
    }
    return null;
  }

  factory DispatchBoard.fromJson(Map<String, dynamic> json) {
    final int schema = _readSchema(json);
    final Map<String, dynamic> flat = switch (schema) {
      1 => json,
      2 => _flattenSchemaTwo(json),
      _ => throw FormatException('Unsupported dispatch board schema $schema.'),
    };
    return DispatchBoard(
      schemaVersion: schema,
      harborName: _text(flat, 'harborName'),
      harborCode: _text(flat, 'harborCode'),
      quay: _text(flat, 'quay'),
      serviceDate: _text(flat, 'serviceDate'),
      tide: _optionalText(flat, 'tide') ?? 'Tide not posted',
      notice: _optionalText(flat, 'notice') ?? '',
      exportedBy: _optionalText(flat, 'exportedBy'),
      assignments: _readAssignments(flat['assignments']),
    );
  }

  static int _readSchema(Map<String, dynamic> json) {
    final Object? raw = json['schema'];
    if (raw == null) {
      return 1;
    }
    if (raw is int) {
      return raw;
    }
    throw const FormatException('The dispatch board "schema" must be an integer.');
  }

  static Map<String, dynamic> _flattenSchemaTwo(Map<String, dynamic> json) {
    final Object? harborRaw = json['harbor'];
    final Object? boardRaw = json['board'];
    if (harborRaw is! Map || boardRaw is! Map) {
      throw const FormatException(
          'A schema 2 dispatch board needs both "harbor" and "board" objects.');
    }
    final Map<String, dynamic> harbor = Map<String, dynamic>.from(harborRaw);
    final Map<String, dynamic> board = Map<String, dynamic>.from(boardRaw);
    return <String, dynamic>{
      ...board,
      'harborName': harbor['name'],
      'harborCode': harbor['code'],
      'quay': harbor['quay'],
      'exportedBy': json['exportedBy'],
    };
  }

  static List<Assignment> _readAssignments(Object? raw) {
    if (raw is! List) {
      throw const FormatException('The board is missing an "assignments" list.');
    }
    final List<Assignment> out = <Assignment>[];
    for (final Object? item in raw) {
      if (item is! Map) {
        throw const FormatException('An assignment is not a JSON object.');
      }
      final Map<String, dynamic> row = Map<String, dynamic>.from(item);
      out.add(Assignment(
        id: _text(row, 'id'),
        vessel: _text(row, 'vessel'),
        berth: _text(row, 'berth'),
        departure: _text(row, 'departure'),
        destination: _text(row, 'destination'),
        passengers: _number(row, 'passengers'),
        seats: _number(row, 'seats'),
        master: _text(row, 'master'),
        status: AssignmentStatus.parse(_text(row, 'status')),
        note: _optionalText(row, 'note') ?? '',
      ));
    }
    return List<Assignment>.unmodifiable(out);
  }

  static String _text(Map<String, dynamic> row, String key) {
    final Object? value = row[key];
    if (value is String && value.trim().isNotEmpty) {
      return value;
    }
    throw FormatException('A board record is missing a valid "$key" string.');
  }

  static String? _optionalText(Map<String, dynamic> row, String key) {
    final Object? value = row[key];
    return value is String ? value : null;
  }

  static int _number(Map<String, dynamic> row, String key) {
    final Object? value = row[key];
    if (value is int) {
      return value;
    }
    throw FormatException('A board record is missing a valid "$key" number.');
  }
}
