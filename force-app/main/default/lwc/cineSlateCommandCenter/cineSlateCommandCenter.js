import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import getCommandCenterSummary from '@salesforce/apex/CineSlateCalendarController.getCommandCenterSummary';

const UTILIZATION_CAP_STYLE = 'width:';

export default class CineSlateCommandCenter extends NavigationMixin(LightningElement) {
    summary;
    errorMessage;
    wiredSummaryResult;
    isRefreshing = false;

    @wire(getCommandCenterSummary)
    wiredSummary(result) {
        this.wiredSummaryResult = result;
        if (result.data) {
            this.summary = result.data;
            this.errorMessage = undefined;
            this.isRefreshing = false;
        } else if (result.error) {
            this.errorMessage = this.extractErrorMessage(result.error);
            this.isRefreshing = false;
        }
    }

    get hasSummary() {
        return Boolean(this.summary);
    }

    get hasError() {
        return Boolean(this.errorMessage);
    }

    get canViewBudget() {
        return Boolean(this.summary?.canViewBudget);
    }

    get canViewExpenses() {
        return Boolean(this.summary?.canViewExpenses);
    }

    get hasProductions() {
        return (this.summary?.productions?.length || 0) > 0;
    }

    get hasUpcomingShoots() {
        return (this.summary?.upcomingShoots?.length || 0) > 0;
    }

    get utilizationPctDisplay() {
        const pct = this.summary?.overallUtilizationPct ?? 0;
        return `${Number(pct).toFixed(1)}%`;
    }

    get utilizationBarStyle() {
        const pct = Math.min(Math.max(Number(this.summary?.overallUtilizationPct ?? 0), 0), 100);
        return `${UTILIZATION_CAP_STYLE} ${pct}%;`;
    }

    get utilizationFillClass() {
        const pct = Number(this.summary?.overallUtilizationPct ?? 0);
        if (pct >= 100) {
            return 'progress-fill fill-critical';
        }
        if (pct >= 80) {
            return 'progress-fill fill-warning';
        }
        return 'progress-fill fill-normal';
    }

    get decoratedProductions() {
        return (this.summary?.productions || []).map((prod) => ({
            ...prod,
            shootProgress: `${prod.completedShootDays ?? 0} / ${prod.totalShootDays ?? 0}`,
            utilizationLabel:
                prod.budgetUtilizationPct !== undefined && prod.budgetUtilizationPct !== null
                    ? `${Number(prod.budgetUtilizationPct).toFixed(1)}%`
                    : '-',
            alertLabel: prod.budgetAlertStatus || 'Normal',
            alertBadgeClass: this.resolveAlertClass(prod.budgetAlertStatus)
        }));
    }

    get decoratedUpcomingShoots() {
        return (this.summary?.upcomingShoots || []).map((sd) => ({
            ...sd,
            crewSummary: `${sd.activeCrewCount ?? 0} active crew`
        }));
    }

    async handleRefreshAll() {
        this.isRefreshing = true;
        try {
            const promises = [];
            if (this.wiredSummaryResult) {
                promises.push(refreshApex(this.wiredSummaryResult));
            }
            const calendarCmp = this.template.querySelector('c-cine-slate-shoot-calendar');
            if (calendarCmp) {
                promises.push(calendarCmp.refreshCalendar());
            }
            await Promise.all(promises);
        } catch (err) {
            this.errorMessage = this.extractErrorMessage(err);
        } finally {
            this.isRefreshing = false;
        }
    }

    handleOpenRecord(event) {
        const recordId = event.currentTarget.dataset.recordId;
        const objectApiName = event.currentTarget.dataset.objectApi;
        if (!recordId) {
            return;
        }
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId,
                objectApiName,
                actionName: 'view'
            }
        });
    }

    handleOpenObjectHome(event) {
        const objectApiName = event.currentTarget.dataset.objectApi;
        if (!objectApiName) {
            return;
        }
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName,
                actionName: 'list'
            },
            state: {
                filterName: 'Recent'
            }
        });
    }

    resolveAlertClass(alertStatus) {
        if (alertStatus === 'Critical') {
            return 'alert-pill alert-critical';
        }
        if (alertStatus === 'Warning') {
            return 'alert-pill alert-warning';
        }
        return 'alert-pill alert-normal';
    }

    extractErrorMessage(error) {
        if (!error) {
            return 'Unexpected error loading Command Center.';
        }
        if (Array.isArray(error.body)) {
            return error.body.map((e) => e.message).join('; ');
        }
        if (error.body && typeof error.body.message === 'string') {
            return error.body.message;
        }
        if (typeof error.message === 'string') {
            return error.message;
        }
        return 'Unable to load CineSlate Command Center.';
    }
}
