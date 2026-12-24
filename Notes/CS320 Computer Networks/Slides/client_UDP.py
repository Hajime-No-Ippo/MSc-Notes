from socket import * #import pythons socket module

#serverName = 'hostname'#Should be a string for the hostname or an IP address (string - '149.123.123.123')
serverName = gethostbyname(gethostname())#this just gets my own ip address as a string using a python function from the socket module
serverPort = 12000 #set an integer variable to port number on server we wish to connect to

clientSocket = socket(AF_INET, SOCK_DGRAM)#create socket using IPv4 protocol and UDP protocol

message = raw_input('Input lowercase sentence:')#in built python command
clientSocket.sendto(message,(serverName, serverPort))
#This line attaches the servers address (IP address and port number) to the message, 
#and sends the resulting packet into the processs socket.
#Note source address is also (implicitly) attached to the packet
#Sending a client-to-server message via a UDP socket is that simple!

modifiedMessage, serverAddress = clientSocket.recvfrom(2048)
#When a packet arrives from the Internet at the clients socket, the packets data is put 
#into the variable modifiedMessage and the packets source address is put into the variable serverAddress. 
#contains both the servers IP address and the servers port
#The method recvfrom also takes the buffer size 2048 as input. 
#(This buffer size works for most purposes.)

print modifiedMessage

clientSocket.close()
#Close the socket.