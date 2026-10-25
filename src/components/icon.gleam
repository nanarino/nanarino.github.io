import gleam/list
import lustre/attribute.{type Attribute}
import lustre/element.{type Element}
import lustre/element/html

pub fn outline_clover(rotation: String) -> Element(msg) {
  mask(
    "icons/outline-clover.svg",
    [
      #("width", "1em"),
      #("height", "1em"),
      #("transform", "rotate(" <> rotation <> ") rotateY(180deg)"),
    ],
    [],
  )
}

pub fn mask(
  src: String,
  styles: List(#(String, String)),
  attributes: List(Attribute(msg)),
) -> Element(msg) {
  let mask = "url(" <> src <> ") center / contain no-repeat"
  html.span(
    [
      attribute.styles(list.append(
        [
          #("display", "inline-block"),
          #("background-color", "currentColor"),
          #("mask", mask),
          #("-webkit-mask", mask),
        ],
        styles,
      )),
      ..attributes
    ],
    [],
  )
}
