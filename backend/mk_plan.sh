set -e
cd /tmp/Gym-App/backend
BASE=http://localhost:8099/api/v1
login() { curl -s -X POST $BASE/auth/login -H 'content-type: application/json' -d "{\"email\":\"$1\",\"password\":\"Demo!2026\"}"; }
CT=$(login demo.coach1@fitclub-demo.test | jq -r '.data.access_token')
CL=$(login demo.client1@fitclub-demo.test | jq -r '.data.access_token')
CID=$(login demo.client1@fitclub-demo.test | jq -r '.data.user.id')
echo "client=$CID"
echo "$CL" > /tmp/demo_tok.txt
W=$(curl -s -X POST $BASE/coach/workouts -H "authorization: Bearer $CT" -H 'content-type: application/json' -d '{
  "title":"PUSH DAY",
  "level":"intermediate",
  "duration_minutes":60,
  "exercises":[
    {"catalogue_id":"6b0700a2-0675-5a1e-b1f7-36a4935a5839","name":"barbell bench press","sets":4,"reps":"10","rest_seconds":90,"target_weight_kg":40,"target_muscle":"pectorals"},
    {"catalogue_id":"e0a81442-1d59-58b3-ae4f-b6e90676c487","name":"shoulder press (with band)","sets":3,"reps":"12","rest_seconds":60,"target_muscle":"front delts"},
    {"catalogue_id":"35fb0326-e268-53e2-8e98-96e3a7ce8957","name":"cable triceps pushdown (v bar)","sets":4,"reps":"12","rest_seconds":60,"target_weight_kg":25,"target_muscle":"triceps"},
    {"catalogue_id":"1e39dd7a-c79b-5048-aa9a-46cc15a6925a","name":"band lateral raise","sets":3,"reps":"15","rest_seconds":45,"target_muscle":"side delts"}
  ]}')
WID=$(echo "$W" | jq -r '.data.workout.id')
echo "workout=$WID rows=$(echo "$W" | jq -r '.data.exercises|length')"
D=$(date -d tomorrow +%F)
A=$(curl -s -X POST $BASE/coach/assignments -H "authorization: Bearer $CT" -H 'content-type: application/json' -d "{\"workout_id\":\"$WID\",\"client_id\":\"$CID\",\"scheduled_for\":\"$D\"}")
AID=$(echo "$A" | jq -r '.data.assignment.id')
echo "assignment=$AID for $D"
echo "$AID" > /tmp/plan_assignment.txt
curl -s "$BASE/client/workouts/$AID" -H "authorization: Bearer $CL" > /tmp/wd.json
jq '.data | {coach: .assignment.coach_name, title: .assignment.title, n: (.exercises|length), statuses: .exercise_status, rows: [.exercises[] | {id, name, sets, reps, catalogue_id, body_part, body_part_ar, media_path, target_weight_kg, rest_seconds, n_instr: ((.instructions // [])|length), n_sec: ((.secondary_muscles // [])|length)}]}' /tmp/wd.json
