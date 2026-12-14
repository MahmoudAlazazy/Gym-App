/**
 * The tables and views this console touches, typed from the project's own SQL
 * (`schema.sql`, `16-coach-applications.sql`, `18-delta-goal-profile-and-met.sql`
 * and `19-admin-console.sql`) and confirmed against the live project.
 *
 * Only the columns the console reads or writes are listed. Anything absent here
 * is not selected anywhere, so the console cannot drift into reading a column the
 * database does not have.
 */

export type Role = 'client' | 'coach' | 'admin';
export type SubscriptionStatus = 'pending' | 'active' | 'past_due' | 'canceled' | 'expired' | 'rejected';
export type PaymentStatus = 'pending' | 'paid' | 'failed' | 'refunded';
export type ApplicationStatus = 'draft' | 'pending' | 'approved' | 'rejected';
export type GoalValue = 'lose_weight' | 'build_muscle' | 'get_in_shape' | 'general_fitness';
export type ExperienceValue = 'beginner' | 'intermediate' | 'advanced';
export type EnvironmentValue = 'gym' | 'home';
export type CommissionBasis = 'coach_subscription' | 'client_payment' | 'both';

type Table<Row, Insert = Partial<Row>, Update = Partial<Row>> = {
  Row: Row;
  Insert: Insert;
  Update: Update;
  Relationships: [];
};

export type Database = {
  public: {
    Tables: {
      profiles: Table<{
        id: string;
        role: Role;
        full_name: string | null;
        phone: string | null;
        avatar_url: string | null;
        created_at: string;
        updated_at: string;
      }>;
      coaches: Table<{
        id: string;
        headline: string | null;
        bio: string | null;
        specialty: string | null;
        city: string | null;
        years_experience: number | null;
        rating: number;
        reviews_count: number;
        clients_count: number;
        is_listed: boolean;
        display_name: string | null;
        specialities: string[];
        applied_at: string | null;
      }>;
      plans: Table<{
        id: string;
        coach_id: string;
        name: string;
        description: string | null;
        price_cents: number;
        currency: string;
        interval_months: number;
        sessions_per_month: number | null;
        features: string[];
        is_active: boolean;
        sort_order: number;
      }>;
      subscriptions: Table<{
        id: string;
        client_id: string;
        coach_id: string;
        plan_id: string;
        status: SubscriptionStatus;
        started_at: string | null;
        current_period_end: string | null;
        canceled_at: string | null;
        paymob_order_id: string | null;
        /** Object name inside the private `receipts` bucket: "<client id>/<file>". */
        receipt_path: string | null;
        receipt_uploaded_at: string | null;
        reviewed_at: string | null;
        reviewed_by: string | null;
        review_note: string | null;
        created_at: string;
      }>;
      payments: Table<{
        id: string;
        subscription_id: string | null;
        paymob_order_id: string | null;
        paymob_transaction_id: string | null;
        amount_cents: number | null;
        currency: string | null;
        status: PaymentStatus;
        created_at: string;
      }>;
      coach_applications: Table<{
        id: string;
        user_id: string;
        full_name: string | null;
        email: string | null;
        phone: string | null;
        date_of_birth: string | null;
        country: string | null;
        specialities: string[];
        years_experience: number | null;
        certifications: string | null;
        bio: string | null;
        verification_path: string | null;
        status: ApplicationStatus;
        submitted_at: string | null;
        reviewed_at: string | null;
        reviewed_by: string | null;
        review_note: string | null;
        created_at: string;
      }>;
      client_goal_profiles: Table<{
        id: string;
        client_id: string;
        goal: GoalValue;
        weight_kg: number | null;
        height_cm: number | null;
        age: number | null;
        experience: ExperienceValue | null;
        days_per_week: number | null;
        environment: EnvironmentValue | null;
        injuries: string | null;
        preferred_time: string | null;
        completed_at: string | null;
        created_at: string;
      }>;
      platform_settings: Table<{
        id: string;
        commission_percent_coach_subscription: number | null;
        commission_percent_client_payment: number | null;
        commission_basis: CommissionBasis | null;
        updated_at: string;
        updated_by: string | null;
      }>;
    };
    Views: {
      current_goal_profile: {
        Row: {
          client_id: string;
          goal: GoalValue;
          experience: ExperienceValue | null;
          days_per_week: number | null;
          environment: EnvironmentValue | null;
          completed_at: string | null;
          created_at: string;
        };
        Relationships: [];
      };
      platform_revenue_monthly: {
        Row: {
          month: string;
          currency: string;
          gross_cents: number;
          payment_count: number;
        };
        Relationships: [];
      };
      coach_earnings: {
        Row: {
          coach_id: string;
          currency: string;
          gross_cents: number;
          payment_count: number;
          last_payment_at: string | null;
        };
        Relationships: [];
      };
    };
    Functions: {
      approve_coach_application: {
        Args: { p_application: string; p_approve: boolean; p_note?: string | null };
        Returns: string;
      };
      /** The one place a pending subscription becomes active or rejected. Returns the subscription row. */
      review_subscription: {
        Args: {
          p_subscription: string;
          p_reviewer: string;
          p_decision: string;
          p_note?: string | null;
        };
        Returns: { id: string; status: string } | null;
      };
    };
    Enums: Record<string, never>;
    CompositeTypes: Record<string, never>;
  };
};
