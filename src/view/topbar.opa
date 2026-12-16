module Topbar {
  private client function logout(_) {
    match (Action.check(User.logout, "Could not end this session.")) {
    case {success}: Client.goto("/")
    case {failure:message}: Dom.set_text(#notice, message)
    }
  }

  function html(signed_in) {
    controls = match (signed_in) {
    case {guest}:
      <button type="button" command="show-modal" commandfor="signin">Sign in</button>
    case ~{user}:
      <button type="button" command="show-modal" commandfor="msgbox">New message</button>
      <details>
        <summary>@{User.get_name(user)}</summary>
        <button type="button" onclick={logout}>Sign out</button>
      </details>
    }
    <nav aria-label="Main">
      <a href="/" class="brand">Birdy</a>
      {controls}
    </nav>
  }
}
