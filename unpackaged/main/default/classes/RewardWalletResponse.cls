public class RewardWalletResponse {
    public Integer maxAvailable;
    public Integer leftToEarn;
    public Integer availableToSpend;
    public Integer totalEarned;
    public List<Transaction1> recentTransactions;
    
    public class Transaction1 {
        public String  transactionCode;
        public String  transactionType;
        public String  transactionDate;
        public String  status;
        public String  description;
        public Integer transactionAmount;
        public String  taskRewardCode;
        public String  walletTypeCode;
        public String  walletTypeName;
        public String  notes;
        public String  transactionDetailType;
        public Boolean isPending;
    }
}