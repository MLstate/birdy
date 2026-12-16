module MsgUI {
  private function render_segment(Msg.segment seg) {
    match (seg) {
    case ~{user}: <a class="ref-user" href="/user/{user}">@{user}</a>
    case ~{topic}: <a class="ref-topic" href="/topic/{topic}">#{topic}</a>
    case ~{link}: <a href={link} rel="ugc noreferrer">{Uri.to_string(link)}</a>
    case ~{text}: <>{text}</>
    }
  }

  function xhtml render(Msg.t msg) {
    author = User.get_name(Msg.get_author(msg))
    <article>
      <header>
        <strong><a href="/user/{author}">@{author}</a></strong>
        <small>{Date.to_string(Msg.get_created_at(msg))}</small>
      </header>
      <p>{List.map(render_segment, Msg.analyze(msg))}</p>
    </article>
  }

  private function preview(string text) {
    if (String.length(text) > Msg.max_length) <>Shorten your message to see a preview.</>
    else <>{List.map(render_segment, Msg.analyze_content(text))}</>
  }

  private client function composer() {
    state text = ""
    state posting = false
    state problem = ""
    function remaining() { Msg.max_length - String.length(text) }

    function submit(_) {
      content = text
      if (not(posting) && Msg.valid(content)) {
        posting := true
        problem := ""
        result = Action.check(function() { Msg.store(content) }, "Could not post. Check that you are signed in.")
        match (result) {
        case {success}: Client.reload()
        case {failure:message}:
          problem := message
          posting := false
        }
      }
    }

    <form method="post" options:onsubmit="prevent_default" onsubmit={submit}>
      <header>
        <h2 id=#compose_title>New message</h2>
        <button type="button" command="close" commandfor="msgbox" aria-label="Close">×</button>
      </header>
      <label for="input_box">What's on your mind?</label>
      <textarea id=#input_box rows="4" required="required" aria-describedby="chars_left"
                bind:value={text} readonly={posting}/>
      <section>
        <h3>Preview</h3>
        <p id=#preview_content>{preview(text)}</p>
      </section>
      <p id=#post_error role="alert">{problem}</p>
      <footer>
        <output for="input_box" id=#chars_left class={if (remaining() < 0) ["over"] else []}>
          {remaining()} characters left
        </output>
        <button id=#submit_btn type="submit" disabled={posting || not(Msg.valid(text))}>Post</button>
      </footer>
    </form>
  }

  private client function mount(_) { #msgbox = composer() }

  function modal_window_html() {
    <dialog id=#msgbox aria-labelledby="compose_title" onready={mount}></dialog>
  }
}
