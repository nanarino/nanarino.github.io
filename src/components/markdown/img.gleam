import components/icon
import gleam/dict.{type Dict}
import gleam/option.{type Option, None, Some}
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html

pub fn view(
  _attributes: Dict(String, String),
  src: String,
  alt: String,
  title: Option(String),
) -> Element(a) {
  let title = case title {
    Some(title) -> [attribute.title(title)]
    None -> []
  }

  html.span([attribute.class("na-image")], [
    html.img([
      attribute.src(src),
      attribute.alt(alt),
      attribute.attribute("ondragstart", "return false"),
      attribute.attribute(
        "onerror",
        "this.parentElement.dataset.error='';this.onerror=null",
      ),
      ..title
    ]),
    html.span([attribute.class("na-image-mask")], [eye(src), eye_invisible()]),
  ])
}

fn eye(src: String) -> Element(msg) {
  icon.mask("icons/eye.svg", [#("width", "24px"), #("height", "24px")], [
    attribute.attribute("role", "button"),
    attribute.attribute("aria-label", "Open the image in a new tab"),
    attribute.attribute("data-icon", "interactive-button/outline/eye"),
    attribute.attribute("onclick", "window.open('" <> src <> "')"),
  ])
}

fn eye_invisible() -> Element(msg) {
  icon.mask(
    "icons/eye-invisible.svg",
    [#("width", "24px"), #("height", "24px")],
    [
      attribute.attribute("role", "note"),
      attribute.attribute("aria-label", "The image failed to load"),
      attribute.attribute("aria-disabled", "true"),
      attribute.attribute(
        "data-icon",
        "interactive-button/outline/eye-invisible",
      ),
    ],
  )
}
