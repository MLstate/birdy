module Controller {

  server function dispatcher(Uri.relative url) {
    match (url) {
    #<Ifstatic:BIRDY_ACTIVATION_MAIL>
    case {path: ["activation", username] ...}:
      Signup.activation_page(username)
    #<End>
    case {path:["user", user] ...}:
      Page.user_page(user)
    case {path:["topic", topic] ...}:
      Page.topic_page(topic)
    default:
      match (User.get_logged_user()) {
      case {~user}: Page.user_page(User.get_name(user))
      default: Page.welcome("")
      }
    }
  }

}

resources = @static_resource_directory("resources")

Server.start(Server.http, [
  { register:
    [ { doctype: { html5 } },
      { css: ["/resources/css/style.css"] }
    ]
  },
  { ~resources },
  { dispatch: Controller.dispatcher }
])
