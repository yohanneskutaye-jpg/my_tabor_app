// ============================================================
// models.dart — All Data Models (with Elder role + new modules)
// ============================================================

// ── Role helper ───────────────────────────────────────────────────────────────
enum AppRole { member, admin, finance, secretary, reverend, elder }

AppRole roleFromString(String r) {
  switch (r.toLowerCase()) {
    case 'admin':     return AppRole.admin;
    case 'finance':   return AppRole.finance;
    case 'secretary': return AppRole.secretary;
    case 'reverend':  return AppRole.reverend;
    case 'elder':     return AppRole.elder;
    default:          return AppRole.member;
  }
}

extension AppRoleX on AppRole {
  String get label {
    switch (this) {
      case AppRole.admin:     return 'Admin';
      case AppRole.finance:   return 'Finance Officer';
      case AppRole.secretary: return 'Secretary';
      case AppRole.reverend:  return 'Reverend';
      case AppRole.elder:     return 'Church Elder';
      default:                return 'Member';
    }
  }
  bool get isAdmin     => this == AppRole.admin;
  bool get isFinance   => this == AppRole.finance;
  bool get isSecretary => this == AppRole.secretary;
  bool get isReverend  => this == AppRole.reverend;
  bool get isElder     => this == AppRole.elder;
  bool get isMember    => this == AppRole.member;

  bool get isReverendOrElder => isReverend || isElder;

  bool get canPostAnnouncement => isAdmin || isSecretary;
  bool get canPostEvent        => isAdmin;
  bool get canManageMembers    => isAdmin;
  bool get canAssignRoles      => isAdmin;
  bool get canViewGiving       => isFinance || isAdmin;
  bool get canManageBanks      => isFinance || isAdmin;
  bool get canManageLetters    => isSecretary || isAdmin;
  bool get canPostSermon       => isReverend || isElder || isAdmin;
  bool get canViewAllGroups    => isAdmin || isReverend || isElder;
  bool get canSendGroupMessage => isReverend || isElder;
}

// ── Member ────────────────────────────────────────────────────────────────────
class Member {
  final int keyu;
  final String fname, sname, lname, gender, birthday, pob;
  final String kebele, subcity, village, maritalStatus, memberStatus;
  final String eduLevel, churchCourse, ministry, mobile, email;
  final String thumbnail, id, date;
  final AppRole role;

  Member({
    required this.keyu, required this.fname, required this.sname,
    required this.lname, required this.gender, required this.birthday,
    required this.pob, required this.kebele, required this.subcity,
    required this.village, required this.maritalStatus,
    required this.memberStatus, required this.eduLevel,
    required this.churchCourse, required this.ministry,
    required this.mobile, required this.email, required this.thumbnail,
    required this.id, required this.date, this.role = AppRole.member,
  });

  String get fullName => '$fname $sname $lname'.trim();
  String get initials =>
      '${fname.isNotEmpty ? fname[0] : ''}${lname.isNotEmpty ? lname[0] : ''}'.toUpperCase();

  factory Member.fromJson(Map<String, dynamic> j) => Member(
        keyu: (j['keyu'] ?? 0) is int ? j['keyu'] ?? 0 : int.tryParse('${j['keyu']}') ?? 0,
        fname: j['fname']?.toString() ?? '',
        sname: j['sname']?.toString() ?? '',
        lname: j['lname']?.toString() ?? '',
        gender: j['Gender']?.toString() ?? '',
        birthday: j['Birthday']?.toString() ?? '',
        pob: j['pob']?.toString() ?? '',
        kebele: j['Kebele']?.toString() ?? '',
        subcity: j['Subcity']?.toString() ?? '',
        village: j['Village']?.toString() ?? '',
        maritalStatus: j['Meritalstutes']?.toString() ?? '',
        memberStatus: j['Memberstatus']?.toString() ?? '',
        eduLevel: j['Edulevel']?.toString() ?? '',
        churchCourse: j['Churchcourse']?.toString() ?? '',
        ministry: j['ministry']?.toString() ?? '',
        mobile: j['mobile']?.toString() ?? '',
        email: j['email']?.toString() ?? '',
        thumbnail: j['thumbnail']?.toString() ?? '',
        id: j['id']?.toString() ?? '',
        date: j['date']?.toString() ?? '',
        role: roleFromString(j['role']?.toString() ?? 'member'),
      );

  Map<String, dynamic> toJson() => {
        'keyu': keyu, 'fname': fname, 'sname': sname, 'lname': lname,
        'Gender': gender, 'Birthday': birthday, 'pob': pob,
        'Kebele': kebele, 'Subcity': subcity, 'Village': village,
        'Meritalstutes': maritalStatus, 'Memberstatus': memberStatus,
        'Edulevel': eduLevel, 'Churchcourse': churchCourse,
        'ministry': ministry, 'mobile': mobile, 'email': email,
        'thumbnail': thumbnail, 'id': id, 'date': date,
        'role': role.name,
      };
}

// ── Church Event ──────────────────────────────────────────────────────────────
class ChurchEvent {
  final int id;
  final String title, date, content;
  ChurchEvent({required this.id, required this.title,
      required this.date, required this.content});
  factory ChurchEvent.fromJson(Map<String, dynamic> j) => ChurchEvent(
      id: (j['id'] ?? 0) is int ? j['id'] ?? 0 : int.tryParse('${j['id']}') ?? 0,
      title: j['Title']?.toString() ?? '',
      date: j['Date']?.toString() ?? '',
      content: j['content']?.toString() ?? '');
}

// ── Announcement ──────────────────────────────────────────────────────────────
class Announcement {
  final int id;
  final String title, content, times;
  Announcement({required this.id, required this.title,
      required this.content, required this.times});
  factory Announcement.fromJson(Map<String, dynamic> j) => Announcement(
      id: (j['announcement_id'] ?? 0) is int
          ? j['announcement_id'] ?? 0
          : int.tryParse('${j['announcement_id']}') ?? 0,
      title: j['title']?.toString() ?? '',
      content: j['content']?.toString() ?? '',
      times: j['times']?.toString() ?? '');
}

// ── Bank Account ──────────────────────────────────────────────────────────────
class BankAccount {
  final int id;
  final String bankName, accountNumber, branch;
  BankAccount({required this.id, required this.bankName,
      required this.accountNumber, required this.branch});
  factory BankAccount.fromJson(Map<String, dynamic> j) => BankAccount(
      id: (j['id'] ?? 0) is int ? j['id'] ?? 0 : int.tryParse('${j['id']}') ?? 0,
      bankName: j['Bank_Name']?.toString() ?? '',
      accountNumber: j['Account_Number']?.toString() ?? '',
      branch: j['Branch']?.toString() ?? '');
}

// ── Letter Request ────────────────────────────────────────────────────────────
class LetterRequest {
  final int id;
  final String memberName, memberMobile, letterType, purpose, requestDate;
  final String status, adminNote, createdAt;

  LetterRequest({
    this.id = 0,
    required this.memberName, required this.memberMobile,
    required this.letterType, required this.purpose,
    required this.requestDate, this.status = 'Pending',
    this.adminNote = '', this.createdAt = '',
  });

  factory LetterRequest.fromJson(Map<String, dynamic> j) => LetterRequest(
      id: (j['id'] ?? 0) is int ? j['id'] ?? 0 : int.tryParse('${j['id']}') ?? 0,
      memberName: j['member_name']?.toString() ?? '',
      memberMobile: j['member_mobile']?.toString() ?? '',
      letterType: j['letter_type']?.toString() ?? '',
      purpose: j['purpose']?.toString() ?? '',
      requestDate: j['request_date']?.toString() ?? '',
      status: j['status']?.toString() ?? 'Pending',
      adminNote: j['admin_note']?.toString() ?? '',
      createdAt: j['created_at']?.toString() ?? '');
}

// ── Giving Record ─────────────────────────────────────────────────────────────
class GivingRecord {
  final String id, amount, trcode, payTime, type, purpose;
  final String mobile;
  GivingRecord({
    required this.id, required this.amount, required this.trcode,
    required this.payTime, required this.type, required this.purpose,
    this.mobile = '',
  });
  factory GivingRecord.fromJson(Map<String, dynamic> j) => GivingRecord(
      id: j['id']?.toString() ?? '',
      amount: j['Amount']?.toString() ?? '0',
      trcode: j['Trcode']?.toString() ?? '',
      payTime: j['paytime']?.toString() ?? '',
      type: j['type']?.toString() ?? '',
      purpose: j['purpose']?.toString() ?? '',
      mobile: j['na']?.toString() ?? '');
}

// ── Sermon ────────────────────────────────────────────────────────────────────
class Sermon {
  final int id;
  final String title, content, scripture, authorName, createdAt, type;
  Sermon({
    required this.id, required this.title, required this.content,
    required this.scripture, required this.authorName,
    required this.createdAt, this.type = 'Sermon',
  });
  factory Sermon.fromJson(Map<String, dynamic> j) => Sermon(
      id: (j['id'] ?? 0) is int ? j['id'] ?? 0 : int.tryParse('${j['id']}') ?? 0,
      title: j['title']?.toString() ?? '',
      content: j['content']?.toString() ?? '',
      scripture: j['scripture']?.toString() ?? '',
      authorName: j['author_name']?.toString() ?? '',
      createdAt: j['created_at']?.toString() ?? '',
      type: j['type']?.toString() ?? 'Sermon');
}

// ── Finance Summary ───────────────────────────────────────────────────────────
class FinanceSummary {
  final double titheTotal, offeringTotal, givingTotal, grand;
  final int titheCount, offeringCount, givingCount;
  FinanceSummary({
    required this.titheTotal, required this.offeringTotal,
    required this.givingTotal, required this.grand,
    required this.titheCount, required this.offeringCount,
    required this.givingCount,
  });
  factory FinanceSummary.fromJson(Map<String, dynamic> j) {
    final s = j['summary'] ?? {};
    double parse(dynamic v) => double.tryParse('$v') ?? 0;
    int parseInt(dynamic v) => int.tryParse('$v') ?? 0;
    return FinanceSummary(
      titheTotal:    parse(s['tithe']?['total']),
      offeringTotal: parse(s['offering']?['total']),
      givingTotal:   parse(s['giving']?['total']),
      grand:         parse(s['grand']),
      titheCount:    parseInt(s['tithe']?['count']),
      offeringCount: parseInt(s['offering']?['count']),
      givingCount:   parseInt(s['giving']?['count']),
    );
  }
}

// ── Family Group Member ───────────────────────────────────────────────────────
class FamilyGroupMember {
  final int id;
  final String mobile, fullName, relationship, groupRole;
  FamilyGroupMember({
    required this.id, required this.mobile,
    required this.fullName, required this.relationship,
    this.groupRole = 'member',
  });
  bool get isLeader => groupRole == 'leader';
  factory FamilyGroupMember.fromJson(Map<String, dynamic> j) => FamilyGroupMember(
      id: int.tryParse('${j['id']}') ?? 0,
      mobile: j['mobile']?.toString() ?? '',
      fullName: j['full_name']?.toString() ?? '',
      relationship: j['relationship']?.toString() ?? '',
      groupRole: j['group_role']?.toString() ?? 'member');
}

// ── Family Group ──────────────────────────────────────────────────────────────
class FamilyGroup {
  final int id;
  final String name, createdBy, createdAt;
  final List<FamilyGroupMember> members;
  FamilyGroup({
    required this.id, required this.name,
    required this.createdBy, required this.createdAt,
    this.members = const [],
  });
  factory FamilyGroup.fromJson(Map<String, dynamic> j) => FamilyGroup(
      id: int.tryParse('${j['id']}') ?? 0,
      name: j['name']?.toString() ?? '',
      createdBy: j['created_by']?.toString() ?? '',
      createdAt: j['created_at']?.toString() ?? '',
      members: (j['members'] as List<dynamic>? ?? [])
          .map((m) => FamilyGroupMember.fromJson(m as Map<String, dynamic>))
          .toList());
}

// ── Family Chat Message ───────────────────────────────────────────────────────
class ChatMessage {
  final int id;
  final String senderMobile, senderName, message, sentAt;
  ChatMessage({
    required this.id, required this.senderMobile,
    required this.senderName, required this.message, required this.sentAt,
  });
  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
      id: int.tryParse('${j['id']}') ?? 0,
      senderMobile: j['sender_mobile']?.toString() ?? '',
      senderName: j['sender_name']?.toString() ?? '',
      message: j['message']?.toString() ?? '',
      sentAt: j['sent_at']?.toString() ?? '');
}

// ── Family Schedule ───────────────────────────────────────────────────────────
class FamilySchedule {
  final int id, groupId;
  final String title, type, frequency, scheduledAt, notes, createdBy;
  FamilySchedule({
    required this.id, required this.groupId, required this.title,
    required this.type, required this.frequency,
    required this.scheduledAt, required this.notes, required this.createdBy,
  });
  factory FamilySchedule.fromJson(Map<String, dynamic> j) => FamilySchedule(
      id: int.tryParse('${j['id']}') ?? 0,
      groupId: int.tryParse('${j['group_id']}') ?? 0,
      title: j['title']?.toString() ?? '',
      type: j['type']?.toString() ?? '',
      frequency: j['frequency']?.toString() ?? '',
      scheduledAt: j['scheduled_at']?.toString() ?? '',
      notes: j['notes']?.toString() ?? '',
      createdBy: j['created_by']?.toString() ?? '');
}

// ── Subgroup Member ───────────────────────────────────────────────────────────
class SubgroupMember {
  final String mobile, fullName;
  final String groupRole;                              // ← ADDED

  SubgroupMember({
    required this.mobile,
    required this.fullName,
    this.groupRole = 'member',                         // ← ADDED
  });

  bool get isLeader => groupRole == 'leader';          // ← ADDED

  factory SubgroupMember.fromJson(Map<String, dynamic> j) => SubgroupMember(
      mobile: j['mobile']?.toString() ?? '',
      fullName: j['full_name']?.toString() ?? '',
      groupRole: j['group_role']?.toString() ?? 'member');  // ← ADDED
}

// ── Subgroup ──────────────────────────────────────────────────────────────────
class Subgroup {
  final int id, categoryId;
  final String name, description, createdAt;
  final List<SubgroupMember> members;

  Subgroup({
    required this.id, required this.categoryId,
    required this.name, required this.description,
    required this.createdAt, this.members = const [],
  });

  List<String> get memberMobiles => members.map((m) => m.mobile).toList();

  factory Subgroup.fromJson(Map<String, dynamic> j) => Subgroup(
      id: int.tryParse('${j['id']}') ?? 0,
      categoryId: int.tryParse('${j['category_id']}') ?? 0,
      name: j['name']?.toString() ?? '',
      description: j['description']?.toString() ?? '',
      createdAt: j['created_at']?.toString() ?? '',
      members: (j['members'] as List<dynamic>? ?? [])
          .map((m) => SubgroupMember.fromJson(m as Map<String, dynamic>))
          .toList());
}

// ── Group Category ────────────────────────────────────────────────────────────
class GroupCategory {
  final int id;
  final String name, description, createdAt;
  final List<Subgroup> subgroups;
  GroupCategory({
    required this.id, required this.name,
    required this.description, required this.createdAt,
    this.subgroups = const [],
  });
  factory GroupCategory.fromJson(Map<String, dynamic> j) => GroupCategory(
      id: int.tryParse('${j['id']}') ?? 0,
      name: j['name']?.toString() ?? '',
      description: j['description']?.toString() ?? '',
      createdAt: j['created_at']?.toString() ?? '',
      subgroups: (j['subgroups'] as List<dynamic>? ?? [])
          .map((s) => Subgroup.fromJson(s as Map<String, dynamic>))
          .toList());
}

// ── Direct Message ────────────────────────────────────────────────────────────
class DirectMessage {
  final int id;
  final String senderMobile, senderName, targetType, targetId, message, sentAt;
  DirectMessage({
    required this.id, required this.senderMobile, required this.senderName,
    required this.targetType, required this.targetId,
    required this.message, required this.sentAt,
  });
  factory DirectMessage.fromJson(Map<String, dynamic> j) => DirectMessage(
      id: int.tryParse('${j['id']}') ?? 0,
      senderMobile: j['sender_mobile']?.toString() ?? '',
      senderName: j['sender_name']?.toString() ?? '',
      targetType: j['target_type']?.toString() ?? '',
      targetId: j['target_id']?.toString() ?? '',
      message: j['message']?.toString() ?? '',
      sentAt: j['sent_at']?.toString() ?? '');
}

// ── App Notification ──────────────────────────────────────────────────────────
class AppNotification {
  final int id;
  final String title, body, type, refId, createdAt;
  final bool isRead;
  AppNotification({
    required this.id, required this.title, required this.body,
    required this.type, required this.refId,
    required this.createdAt, required this.isRead,
  });
  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
      id: int.tryParse('${j['id']}') ?? 0,
      title: j['title']?.toString() ?? '',
      body: j['body']?.toString() ?? '',
      type: j['type']?.toString() ?? '',
      refId: j['ref_id']?.toString() ?? '',
      createdAt: j['created_at']?.toString() ?? '',
      isRead: (j['is_read']?.toString() ?? '0') == '1');
}

// ── Church Account ────────────────────────────────────────────────────────────
class ChurchAccount {
  final int id;
  final String bankName, accountName, accountNumber, mobileMoney, notes;
  ChurchAccount({
    required this.id, required this.bankName, required this.accountName,
    required this.accountNumber, required this.mobileMoney, required this.notes,
  });
  factory ChurchAccount.fromJson(Map<String, dynamic> j) => ChurchAccount(
      id: int.tryParse('${j['id']}') ?? 0,
      bankName: j['bank_name']?.toString() ?? '',
      accountName: j['account_name']?.toString() ?? '',
      accountNumber: j['account_number']?.toString() ?? '',
      mobileMoney: j['mobile_money']?.toString() ?? '',
      notes: j['notes']?.toString() ?? '');
}