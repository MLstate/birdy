abstract type User.name = string

abstract type User.status = {active} or {string activation_code, Date.date expires}

abstract type User.info =
  { Email.email email,
    string username,
    Crypto.Password.digest passwd,
    User.status status,
    list(User.name) follows_users,
    list(Topic.t) follows_topics
  }

// Only the public name belongs in a message or a signed-in user's context.
type User.t = {User.name username}
type User.logged = {guest} or {User.t user}
type User.target = {string author} or {string topic}

module User {
  function string get_name(User.t user) {
    user.username
  }

  private function valid_word(string name) {
    Option.is_some(Parser.try_parse(parser { case [a-zA-Z0-9_\-]+: void }, name))
  }

  private function valid_name(string name) {
    String.length(name) <= 32 && valid_word(name)
  }

  server function option(User.t) with_username(string name) {
    if (valid_name(name) && Db.exists(!/birdy/users[{username: name}]))
      some({username: name})
    else none
  }

  private server function send_registration_email(username, email, code) {
    mail = {Email.default_options with
      from: Email.of_string("no-reply@{Data.main_host}"),
      to: [email],
      subject: "Welcome to Birdy"
    }
    url = "{Data.main_url}/activation/{username}#{code}"
    content =
      <p>Hello {username}!</p>
      <p><a href="{url}">Activate your Birdy account</a> to start messaging. This link expires in 24 hours.</p>
    SmtpClient.try_send_async(mail, {html: content}, SmtpClient.default_options, function(_) { void })
  }

  private server function create(username, email, passwd) {
    #<Ifstatic:BIRDY_ACTIVATION_MAIL>
    code = Binary.to_hex(Crypto.random(32))
    status = {activation_code: Crypto.Hash.sha256_hex(code), expires: Date.advance(Date.now(), Duration.h(24))}
    #<Else>
    status = {active}
    #<End>
    User.info user = {~email, ~username, ~passwd, ~status, follows_users: [], follows_topics: []}
    if (Db.insert_if_absent(@/birdy/users[~{username}], user)) {
      #<Ifstatic:BIRDY_ACTIVATION_MAIL>
      send_registration_email(username, email, code)
      {success: "Account created. Check your email for the activation link."}
      #<Else>
      {success: "Account created. Sign in to start messaging."}
      #<End>
    } else {failure: "That username is already in use."}
  }

  exposed server function outcome(string, string) register(string username, string address, string password) {
    if (not(valid_name(username))) {failure: "Choose a username of 1 to 32 letters, digits, dashes or underscores."}
    else if (not(Crypto.Password.acceptable(password)))
      {failure: "Choose a password of 15 to 128 characters."}
    else if (String.length(address) > 254) {failure: "Enter a valid email address."}
    else match (Email.address_of_string_opt(address)) {
      case {none}: {failure: "Enter a valid email address."}
      case {some: addr}:
        match (Crypto.Password.enroll(password)) {
        case {failure:{invalid}}: {failure: "Choose a password of 15 to 128 characters."}
        case {failure:{blocked}}: {failure: "This password is on the blocklist. Choose a different passphrase."}
        case {failure:{unavailable}}: {failure: "Registration failed. Please try again."}
        case {success:encoded}: create(username, {address: addr, name: none}, encoded)
        }
    }
  }

  #<Ifstatic:BIRDY_ACTIVATION_MAIL>
  exposed server function bool activate_account(string username, string code) {
    if (not(valid_name(username)) || String.length(code) != 64) false
    else match (?/birdy/users[~{username}]/status) {
    case {some: ~{activation_code, expires}}:
      if (expires > Date.now() && activation_code == Crypto.Hash.sha256_hex(code)) {
        /birdy/users[~{username}]/status <- {active}
        true
      } else false
    default: false
    }
  }
  #<End>

  exposed server function outcome(void, string) login(string username, string password) {
    denied = {failure: "Incorrect username or password."}
    if (not(valid_name(username)) || not(Crypto.Password.acceptable(password))) denied
    else {
      account = ?/birdy/users[~{username}].{passwd, status}
      digest = match (account) {
        case {none}: none
        case {some:user}: some(user.passwd)
      }
      if (not(Crypto.Password.verify_optional(password, digest))) denied
      else match (account) {
        case {some:{status:{activation_code: _, ...}, ...}}:
          {failure: "Check your email to activate your account."}
        case {some:{status:{active}, ...}}:
          if (Auth.Provider.establish(username)) {{success}} else denied
        case {none}: denied
      }
    }
  }

  server function User.logged get_logged_user() {
    match (Auth.current_id()) {
    case {none}: {guest}
    case {some: username}: {user: ~{username}}
    }
  }

  exposed server function logout() {
    Auth.logout()
  }

  private server function following(name, User.target target) {
    match (target) {
    case ~{author}:
      List.mem(author, /birdy/users[{username: name}]/follows_users)
    case ~{topic}:
      List.mem(Topic.create(topic), /birdy/users[{username: name}]/follows_topics)
    }
  }

  server function option(bool) follow_state(User.target target) {
    match (get_logged_user()) {
    case {guest}: none
    case {user: me}:
      if (target == {author: me.username}) none
      else some(following(me.username, target))
    }
  }

  exposed server function bool set_following(User.target target, bool desired) {
    match (get_logged_user()) {
    case {guest}: false
    case {user: me}:
      username = me.username
      valid = match (target) {
      case ~{author}: author != username && Option.is_some(with_username(author))
      case ~{topic}: String.length(topic) < 140 && valid_word(topic)
      }
      if (not(valid)) false
      else if (following(username, target) == desired) true
      else {
        match (target) {
        case ~{author}:
          if (desired) /birdy/users[~{username}]/follows_users <+ author
          else /birdy/users[~{username}]/follows_users <-- [author]
        case ~{topic}:
          value = Topic.create(topic)
          if (desired) /birdy/users[~{username}]/follows_topics <+ value
          else /birdy/users[~{username}]/follows_topics <-- [value]
        }
        true
      }
    }
  }
}
