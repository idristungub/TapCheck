import { Controller } from "@hotwired/stimulus"

// Live updates redraw the page. This leaves a form alone while someone is part way through filling it in.
export default class extends Controller {
  static targets = ["field"]

  keep(event) {
    const isBeingRemoved = !event.detail.newElement
    if (!isBeingRemoved && this.fieldTarget.value !== "") event.preventDefault()
  }

  clear(event) {
    if (event.detail.success) this.fieldTarget.value = ""
  }
}
