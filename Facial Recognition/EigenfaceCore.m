function [m, A, Eigenfaces,D] = EigenfaceCore(T)
    

%Find the average vector of the samples
m = mean(T,2); % Computing the average face image m = (1/P)*sum(Tj's)    (j = 1 : P)
Train_Number = size(T,2);

%Calculate the difference vector between each sample and the mean vector.
A = [];  
for i = 1 : Train_Number
    temp = double(T(:,i)) - m; %Calculate the average face value for each sample minus the average face value.
    A = [A temp]; %Combine into an N*N matrix
end

%Solving for eigenvalues ​​and eigenvectors


L = A'*A; %.Calculate the covariance matrix
[V D] = eig(L); %.Find eigenvectors and features

%Selecting feature vectors
L_eig_vec = [];
for i = 1 : size(V,2) 
    if( D(i,i)>1 )
        L_eig_vec = [L_eig_vec V(:,i)];
    end
end

% Dimensional reduction
Eigenfaces = A * L_eig_vec; % Eigenface Acquisition

