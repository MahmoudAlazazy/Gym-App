/// The fork on the account type screen.
///
/// It is carried explicitly from that screen to registration and from there to
/// the right destination, so backing out of registration and coming back cannot
/// silently land someone in the other branch.
enum AccountType {
  client,
  coach;

  static AccountType parse(String? raw) =>
      raw == coach.name ? coach : client;
}
