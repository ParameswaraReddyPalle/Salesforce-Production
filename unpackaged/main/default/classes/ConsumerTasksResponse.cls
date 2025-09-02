public class ConsumerTasksResponse {
    public List<TaskCollection> taskCollections;
    public List<TaskRewardWrapper> otherTaskRewards;  

    public class TaskCollection {
        public String taskCollectionName;
        public List<TaskRewardWrapper> taskRewards;
    }
    public class TaskRewardWrapper {
        public Task            task;
        public TaskDetail      taskDetail;
        public TaskReward      taskReward;
        public ConsumerTaskDto consumerTaskDto;
    }
    public class Task {
        public Integer taskId;
        public String  taskName;
    }
    public class TaskDetail {
        public Integer taskId;
        public Integer taskDetailId;
        public String  taskHeader;
        public String  taskDescription;
    }
    public class TaskReward {
        public String        expiry;
        public RewardDetails rewardDetails;
    }
    public class RewardDetails {
        public Integer rewardAmount;
        public String  rewardType;
    }
    public class ConsumerTaskDto {
        public String  taskStatus;
        public Integer progress;
    }
}