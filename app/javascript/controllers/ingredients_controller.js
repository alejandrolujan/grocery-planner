import { Controller } from "@hotwired/stimulus"

// Adds and removes ingredient rows on the recipe form.
export default class extends Controller {
  static targets = [ "template", "addButton", "row", "destroy" ]

  connect() {
    // Each new row needs a unique index so Rails reads it as a separate nested ingredient.
    // Counting up from the load time never repeats, even for rows added in the same millisecond.
    this.nextIndex = Date.now()
  }

  // Adds three empty rows at a time; blank rows are ignored when the recipe is saved.
  add() {
    for (let i = 0; i < 3; i++) {
      const html = this.templateTarget.innerHTML.replace(/NEW_INGREDIENT/g, (this.nextIndex++).toString())
      this.addButtonTarget.insertAdjacentHTML("beforebegin", html)
    }
  }

  remove(event) {
    const row = event.target.closest("[data-ingredients-target='row']")
    const saved = row.querySelector("input[name$='[id]']")

    if (saved) {
      // A saved ingredient is deleted by the server when the form is saved.
      row.querySelector("[data-ingredients-target='destroy']").value = "1"
      row.hidden = true
    } else {
      row.remove()
    }
  }
}
