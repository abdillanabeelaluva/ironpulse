// Dashboard screen-il kaanikkanulla ella counts, amounts, list enniva orotta packet aayi vekkunnna model.
class DashboardModel {
  // Settings-il save cheytha gym name (set cheythittillel null aayirikkum).
  final String? gymName;

  // Removed allatha total active members-inte ennam.
  final int activeMembersCount;

  // Due date kazhinja members-il ninnu kittanulla total pending fee thuka.
  final double pendingDuesAmount;

  // Ee masam ithuvare collect cheytha total revenue.
  final double thisMonthRevenue;

  // Kazhinja masam collect cheytha total revenue.
  final double lastMonthRevenue;

  // Kazhinja masathekkal ethra % kooduthalo kuravo aanenn kaanikkunna text (e.g., '+12.5% vs last mo').
  final String revenueComparisonText;

  // Adutha 3 divasathinullil fee expire aakunna members-inte ennam.
  final int expiringIn3DaysCount;

  // 90 divasathil kooduthal fee mudangi re-admission vendi varunnavarude ennam.
  final int reAdmissionCount;

  // Fee pending ulla total members-inte ennam.
  final int pendingCount;

  // Thazhe 'Fees Expiring in 3 Days' list-il kaanikkanulla members list.
  final List<ExpiringMemberItem> expiringMembers;

  // Ella values-inum default aayi 0-um empty list-um kodukkunna constructor.
  const DashboardModel({
    this.gymName,
    this.activeMembersCount = 0,
    this.pendingDuesAmount = 0.0,
    this.thisMonthRevenue = 0.0,
    this.lastMonthRevenue = 0.0,
    this.revenueComparisonText = '0% vs last mo',
    this.expiringIn3DaysCount = 0,
    this.reAdmissionCount = 0,
    this.pendingCount = 0,
    this.expiringMembers = const [],
  });

  // Database empty aayirikkumpol ella values-um 0 / null aayi thudanganulla factory.
  factory DashboardModel.empty() => const DashboardModel();
}

// Expiring list-ile oro member card-ilum kaanikkanulla cheriya model.
class ExpiringMemberItem {
  // Member-inte unique ID (detail screen, renewal screen ennivayilekk pass cheyyan).
  final String id;

  // Member-inte full name.
  final String name;

  // Member-inte phone number.
  final String phone;

  // Plan type + PT + bakki divasangal chertha text (e.g., 'Monthly • PT • Expires Tomorrow').
  final String subtitle;

  // CircleAvatar-il kaanikkanulla perinte aadyathe 2 aksharangal (e.g., 'RK').
  final String initials;

  const ExpiringMemberItem({
    required this.id,
    required this.name,
    required this.phone,
    required this.subtitle,
    required this.initials,
  });
}
