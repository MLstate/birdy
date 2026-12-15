module Topbar {
  private client function logout(_) {
    User.logout()
    Client.goto("/")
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
