
DROP TRIGGER IF EXISTS trigger_score_transaction
ON fraud.transactions;

CREATE TRIGGER trigger_score_transaction
BEFORE INSERT ON fraud.transactions
FOR EACH ROW
EXECUTE FUNCTION fraud.score_transaction();
