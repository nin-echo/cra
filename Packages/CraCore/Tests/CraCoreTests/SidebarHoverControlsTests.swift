import CraCore
import Testing

/// The row's ✕ and a folder's count fade through their layers; the hover-sweep scenario holds the app to the budget.
struct SidebarHoverControlsTests {
    @Test func hoverControlsFadeAndAStepHasABudget() {
        #expect(SidebarHoverControls.fades)
        #expect(SidebarHoverControls.stepBudgetMs <= 2)
    }
}
