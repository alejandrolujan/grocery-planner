import { Controller } from "@hotwired/stimulus"

// Asks before saving a recipe with no protein tag, unless it is a side dish (sides usually have none).
// Cancelling stops the submit, so the user stays on the form with everything they typed.
export default class extends Controller {
  static targets = [ "tag", "side" ]
  static values = { message: String }

  confirm(event) {
    if (this.hasSideTarget && this.sideTarget.checked) return
    if (this.tagTargets.some((tag) => tag.checked)) return
    if (!window.confirm(this.messageValue)) event.preventDefault()
  }
}
